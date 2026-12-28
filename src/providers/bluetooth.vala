// Bluetooth for modules: whether it is on, what is connected, and a row for each device. Rows
// carry codes; the words and icons for them are the list's to choose (see data/presets.json).
namespace Island {
    public class BluetoothProvider : Provider {
        // Looking for devices costs power, so it stops by itself.
        private const int SCAN_SECONDS = 30;
        // Changes come in bursts, above all while scanning.
        private const int SETTLE_MS = 200;
        private const string POWER_ROW = "power";

        private Bluez bluez = new Bluez ();
        // What is being done to a device, or that it failed, by its path.
        private HashTable<string, string> doing =
            new HashTable<string, string> (str_hash, str_equal);
        // The connected devices by path, to tell when one comes or goes.
        private HashTable<string, string>? connected = null;
        private string event_device = "";
        private string event = "";
        private int events = 0;
        private uint settle = 0;
        private uint scan = 0;
        private bool stopped = false;

        public BluetoothProvider () {
            bluez.changed.connect (on_changed);
            bluez.connect_to_service.begin ();
        }

        public override void run (string action, string id = "") {
            if (action == "forget") {
                forget.begin (id);
            } else if (action == "toggle" || (action == "pick" && id == POWER_ROW)) {
                toggle_power.begin ();
            } else if (action == "scan") {
                set_scanning.begin (scan == 0);
            } else if (action == "pick" && id != "") {
                foreach (unowned BluetoothDevice device in bluez.devices ()) {
                    if (device.path == id) {
                        use.begin (device);
                    }
                }
            }
        }

        public override void stop () {
            stopped = true;
            if (settle != 0) {
                Source.remove (settle);
                settle = 0;
            }
            if (scan != 0) {
                set_scanning.begin (false);
            }
        }

        // Connected devices first, then paired ones, then what else was found. A row's state is
        // what is being done to it, or else "connected", "saved" or "new".
        public static Json.Array rows (List<BluetoothDevice> devices,
            HashTable<string, string> doing) {
            var sorted = new List<unowned BluetoothDevice> ();
            foreach (unowned BluetoothDevice device in devices) {
                // Without a name there is only an address, which tells nobody anything.
                if (device.name != "") {
                    sorted.insert_sorted (device, compare);
                }
            }
            var items = new Json.Array ();
            foreach (unowned BluetoothDevice device in sorted) {
                var section = device.connected ? "connected"
                    : device.paired ? "saved" : "available";
                var usual = device.connected ? "connected" : device.paired ? "saved" : "new";
                var item = row (device.path, device.kind, doing.lookup (device.path) ?? usual);
                item.set_string_member ("title", device.name);
                item.set_string_member ("section", section);
                item.set_boolean_member ("active", device.connected);
                if (device.connected && device.battery >= 0) {
                    item.set_string_member ("note", "%d%%".printf (device.battery));
                }
                items.add_object_element (item);
            }
            return items;
        }

        private static int compare (BluetoothDevice a, BluetoothDevice b) {
            int rank = (b.connected ? 2 : b.paired ? 1 : 0) - (a.connected ? 2 : a.paired ? 1 : 0);
            return rank != 0 ? rank : strcmp (a.name.casefold (), b.name.casefold ());
        }

        private static Json.Object row (string id, string kind, string state) {
            var item = new Json.Object ();
            item.set_string_member ("id", id);
            item.set_string_member ("kind", kind);
            item.set_string_member ("state", state);
            return item;
        }

        private async void forget (string path) {
            try {
                yield bluez.remove (path);
                doing.remove (path);
            } catch (Error error) {
                warning ("bluetooth: %s", error.message);
            }
        }

        private async void use (BluetoothDevice device) {
            var path = device.path;
            var busy = doing.lookup (path);
            if (busy != null && busy != "failed") {
                return;
            }
            try {
                if (device.connected) {
                    note (path, "disconnecting");
                    yield bluez.disconnect_device (path);
                } else {
                    if (!device.paired) {
                        note (path, "pairing");
                        yield bluez.pair (path);
                    }
                    note (path, "connecting");
                    yield bluez.connect_device (path);
                }
                doing.remove (path);
            } catch (Error error) {
                warning ("bluetooth: %s", error.message);
                doing.insert (path, "failed");
            }
            on_changed ();
        }

        private async void toggle_power () {
            try {
                yield bluez.set_powered (!bluez.powered);
            } catch (Error error) {
                // Such as a radio switched off in hardware.
                warning ("bluetooth: %s", error.message);
            }
        }

        private async void set_scanning (bool on) {
            if (scan != 0) {
                Source.remove (scan);
                scan = 0;
            }
            if (on) {
                scan = Timeout.add_seconds (SCAN_SECONDS, on_scan_over);
            }
            try {
                yield bluez.set_discovering (on);
            } catch (Error error) {
                warning ("bluetooth: %s", error.message);
            }
        }

        private bool on_scan_over () {
            scan = 0;
            set_scanning.begin (false);
            return Source.REMOVE;
        }

        private void note (string path, string status) {
            doing.insert (path, status);
            show_now ();
        }

        // What the user did shows at once. The wait is for the service's bursts of changes.
        private void show_now () {
            if (stopped) {
                return;
            }
            if (settle != 0) {
                Source.remove (settle);
                settle = 0;
            }
            read ();
        }

        private void on_changed () {
            if (settle == 0 && !stopped) {
                settle = Timeout.add (SETTLE_MS, read);
            }
        }

        private bool read () {
            settle = 0;
            if (!bluez.present) {
                publish_missing ();
                return Source.REMOVE;
            }
            var state = new Json.Object ();
            var devices = bluez.devices ();
            var names = follow_connections (devices);
            state.set_string_member ("text", bluez.powered ? names : "");
            state.set_string_member ("state",
                !bluez.powered ? "off" : names != "" ? "connected" : "on");
            // Popups show when this changes, which is when a device comes or goes.
            state.set_string_member ("key", events > 0 ? events.to_string () : "");
            state.set_string_member ("device", event_device);
            state.set_string_member ("event", event);

            Json.Array items;
            if (bluez.powered) {
                items = rows (devices, doing);
            } else {
                items = new Json.Array ();
                items.add_object_element (row (POWER_ROW, "", "off"));
            }
            state.set_string_member ("scanning", bluez.discovering.to_string ());
            state.set_array_member ("items", items);
            publish (state);
            return Source.REMOVE;
        }

        // The connected devices' names, noting which one just came or went.
        private string follow_connections (List<BluetoothDevice> devices) {
            var now = new HashTable<string, string> (str_hash, str_equal);
            string[] names = {};
            foreach (unowned BluetoothDevice device in devices) {
                if (!device.connected) {
                    continue;
                }
                now.insert (device.path, device.name);
                names += device.name;
                if (connected != null && !connected.contains (device.path)) {
                    record (device.name, "connected");
                }
            }
            if (connected != null) {
                connected.foreach ((path, name) => {
                    if (!now.contains (path)) {
                        record (name, "disconnected");
                    }
                });
            }
            connected = now;
            return string.joinv (", ", names);
        }

        private void record (string device, string what) {
            event_device = device;
            event = what;
            events++;
        }
    }
}
