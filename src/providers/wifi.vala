// The network for modules: Wi-Fi through iwd and whether a cable is in. Rows carry codes; the
// words and icons for them are the list's to choose (see data/presets.json).
namespace Island {
    public class WifiProvider : Provider {
        private const int SETTLE_MS = 200;
        // A list being opened looks around again, but not every time.
        private const int64 SCAN_AGAIN_US = 20 * 1000000;
        // Given up, if no password is typed.
        private const int PASSWORD_SECONDS = 90;
        private const string POWER_ROW = "power";

        private Iwd iwd = new Iwd ();
        // What is being done to a network, or that it failed, by its path.
        private HashTable<string, string> doing =
            new HashTable<string, string> (str_hash, str_equal);
        // The row waiting for a password, kept unchanged so that typing isn't interrupted.
        private Json.Object? asking = null;
        private string asking_path = "";
        // Networks whose question was closed, whose failing to connect is therefore no news.
        private GenericSet<string> given_up = new GenericSet<string> (str_hash, str_equal);
        private string[] cables = {};
        private string? network = null;
        private string event_network = "";
        private string event = "";
        private int events = 0;
        private int64 scanned = 0;
        private uint settle = 0;
        private uint patience = 0;
        private uint subscription = 0;
        private DBusConnection? bus = null;
        private bool stopped = false;

        public WifiProvider () {
            iwd.changed.connect (on_changed);
            iwd.agent.asked.connect (on_password_wanted);
            iwd.agent.withdrawn.connect (on_password_withdrawn);
            iwd.connect_to_service.begin ();
            follow_cables.begin ();
        }

        public override void run (string action, string id = "") {
            if (action == "toggle" || (action == "pick" && id == POWER_ROW)) {
                toggle_power.begin ();
            } else if (action == "scan") {
                scan.begin ();
            } else if (action == "shown") {
                cables = Wired.connected ();
                if (get_monotonic_time () - scanned > SCAN_AGAIN_US) {
                    scan.begin ();
                }
                on_changed ();
            } else if (action == "cancel" || action == "hidden") {
                // Nobody can answer a question on a page that was left.
                cancel_question ();
            } else if (action == "pick" || action == "forget") {
                use.begin (id, action == "forget");
            }
        }

        public override void enter (string id, string text) {
            if (id == asking_path && text != "") {
                doing.insert (id, "connecting");
                answer (text);
            }
        }

        public override void stop () {
            // First, so that giving up the question publishes nothing.
            stopped = true;
            answer (null);
            iwd.stop ();
            if (settle != 0) {
                Source.remove (settle);
                settle = 0;
            }
            if (subscription != 0) {
                bus.signal_unsubscribe (subscription);
                subscription = 0;
            }
        }

        // How many bars, from 1 to 4, a signal in hundredths of a dBm is worth.
        public static int bars (int level) {
            return level >= -5500 ? 4 : level >= -6500 ? 3 : level >= -7500 ? 2 : 1;
        }

        // The connected network first, then saved ones, then the rest. A row's state is what is
        // being done to it, or else "connected", "saved", "open", "secured" or "enterprise".
        public static Json.Object row (WifiNetwork network, string? doing) {
            var usual = network.connected ? "connected"
                : network.saved != "" ? "saved"
                : network.security == "open" ? "open"
                : network.security == "8021x" ? "enterprise" : "secured";
            var item = new Json.Object ();
            item.set_string_member ("id", network.path);
            item.set_string_member ("title", network.name);
            var lock = network.security == "open" ? "open" : "locked";
            item.set_string_member ("kind", "%s-%d".printf (lock, bars (network.signal_level)));
            item.set_string_member ("state", doing ?? usual);
            item.set_string_member ("section", network.connected ? "connected"
                : network.saved != "" ? "saved" : "available");
            item.set_boolean_member ("active", network.connected);
            return item;
        }

        // A cable's changes come from systemd-networkd, where it runs.
        private async void follow_cables () {
            cables = Wired.connected ();
            try {
                bus = yield Bus.get (BusType.SYSTEM);
                if (stopped) {
                    return;
                }
                subscription = bus.signal_subscribe ("org.freedesktop.network1",
                    "org.freedesktop.DBus.Properties", "PropertiesChanged", null, null,
                    DBusSignalFlags.NONE, on_link_changed);
            } catch (Error error) {
                debug ("%s", error.message);
            }
            on_changed ();
        }

        private void on_link_changed (DBusConnection connection, string? sender, string path,
            string interface_name, string name, Variant arguments) {
            cables = Wired.connected ();
            on_changed ();
        }

        private async void toggle_power () {
            try {
                yield iwd.set_powered (!iwd.powered);
            } catch (Error error) {
                warning ("wifi: %s", error.message);
            }
        }

        private async void scan () {
            scanned = get_monotonic_time ();
            try {
                yield iwd.scan ();
            } catch (Error error) {
                // Such as being busy with another scan.
                debug ("%s", error.message);
            }
        }

        private async void use (string path, bool forget) {
            var networks = yield iwd.networks ();
            foreach (unowned WifiNetwork network in networks) {
                if (network.path != path) {
                    continue;
                }
                // iwd asks one thing at a time, so another network would wait behind an open
                // question for ever. A second click on the row that asks only closes it.
                bool asked = path == asking_path;
                cancel_question ();
                if (asked && !forget) {
                    return;
                }
                try {
                    if (forget) {
                        if (network.saved != "") {
                            doing.remove (path);
                            yield iwd.forget (network.saved);
                        }
                    } else if (network.connected) {
                        note (path, "disconnecting");
                        yield iwd.disconnect_network ();
                        doing.remove (path);
                    } else if (network.security != "8021x" || network.saved != "") {
                        var busy = doing.lookup (path);
                        if (busy != null && busy != "failed" && busy != "rejected") {
                            return;
                        }
                        note (path, "connecting");
                        yield iwd.connect_network (path);
                        doing.remove (path);
                    }
                } catch (Error error) {
                    // Giving up on a password is no failure.
                    if (given_up.remove (path) || "Abort" in error.message
                        || "Canceled" in error.message) {
                        doing.remove (path);
                    } else {
                        warning ("wifi: %s", error.message);
                        // Only a saved network has something to forget.
                        doing.insert (path, network.saved != "" ? "failed" : "rejected");
                    }
                }
                on_changed ();
                return;
            }
        }

        private void on_password_wanted (string path) {
            ask_for.begin (path);
        }

        private async void ask_for (string path) {
            var networks = yield iwd.networks ();
            foreach (unowned WifiNetwork network in networks) {
                if (network.path == path) {
                    asking_path = path;
                    asking = row (network, "password");
                    doing.insert (path, "password");
                    patience = Timeout.add_seconds (PASSWORD_SECONDS, on_patience_over);
                    show_now ();
                    return;
                }
            }
            iwd.agent.finish (null);
        }

        private void cancel_question () {
            if (asking_path == "") {
                return;
            }
            given_up.add (asking_path);
            doing.remove (asking_path);
            answer (null);
        }

        private void answer (string? password) {
            if (patience != 0) {
                Source.remove (patience);
                patience = 0;
            }
            asking = null;
            asking_path = "";
            iwd.agent.finish (password);
            show_now ();
        }

        private bool on_patience_over () {
            patience = 0;
            cancel_question ();
            return Source.REMOVE;
        }

        private void on_password_withdrawn () {
            cancel_question ();
        }

        private void note (string path, string status) {
            doing.insert (path, status);
            show_now ();
        }

        // What the user did shows at once. The wait is for iwd's bursts of changes.
        private void show_now () {
            if (stopped) {
                return;
            }
            if (settle != 0) {
                Source.remove (settle);
                settle = 0;
            }
            read.begin ();
        }

        private void on_changed () {
            if (settle == 0 && !stopped) {
                settle = Timeout.add (SETTLE_MS, on_settled);
            }
        }

        private bool on_settled () {
            settle = 0;
            read.begin ();
            return Source.REMOVE;
        }

        private async void read () {
            var networks = yield iwd.networks ();
            if (!iwd.present && cables.length == 0) {
                publish_missing ();
                return;
            }
            var state = new Json.Object ();

            var items = new Json.Array ();
            foreach (unowned string cable in cables) {
                var item = new Json.Object ();
                item.set_string_member ("id", cable);
                item.set_string_member ("title", cable);
                item.set_string_member ("kind", "wired");
                item.set_string_member ("state", "wired");
                item.set_string_member ("section", "connected");
                item.set_boolean_member ("active", true);
                items.add_object_element (item);
            }
            // Connected first, then saved ones, then the rest, each as iwd ordered them.
            var current = "";
            for (int rank = 0; rank < 3; rank++) {
                foreach (unowned WifiNetwork network in networks) {
                    if ((network.connected ? 0 : network.saved != "" ? 1 : 2) != rank) {
                        continue;
                    }
                    if (network.connected) {
                        current = network.name;
                    }
                    items.add_object_element (network.path == asking_path
                        ? asking : row (network, doing.lookup (network.path)));
                }
            }
            if (iwd.present && !iwd.powered) {
                var item = new Json.Object ();
                item.set_string_member ("id", POWER_ROW);
                item.set_string_member ("state", "off");
                items.add_object_element (item);
            }

            follow_network (current);
            state.set_string_member ("text",
                current != "" ? current : cables.length > 0 ? cables[0] : "");
            state.set_string_member ("state", current != "" ? "connected"
                : cables.length > 0 ? "wired" : iwd.powered ? "on" : "off");
            // Popups show when this changes, which is when a network is joined or left.
            state.set_string_member ("key", events > 0 ? events.to_string () : "");
            state.set_string_member ("network", event_network);
            state.set_string_member ("event", event);
            state.set_string_member ("scanning", iwd.scanning.to_string ());
            state.set_array_member ("items", items);
            publish (state);
        }

        private void follow_network (string current) {
            if (network != null && network != current) {
                event_network = current != "" ? current : network;
                event = current != "" ? "connected" : "disconnected";
                events++;
            }
            network = current;
        }
    }
}
