// Bluetooth for modules: whether it is on, what is connected, and a row for each device.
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

        public BluetoothProvider () {
            bluez.changed.connect (on_changed);
            bluez.connect_to_service.begin ();
        }

        public override void run (string action, string id = "") {
            if (action == "toggle" || (action == "pick" && id == POWER_ROW)) {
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
            if (settle != 0) {
                Source.remove (settle);
                settle = 0;
            }
            if (scan != 0) {
                set_scanning.begin (false);
            }
        }

        // Connected devices first, then paired ones, then what else was found.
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
                var status = doing.lookup (device.path);
                if (status == null) {
                    status = device.connected ? "Connected"
                        : device.paired ? "Paired" : "Not paired";
                    if (device.connected && device.battery >= 0) {
                        status += " · %d%%".printf (device.battery);
                    }
                }
                items.add_object_element (
                    row (device.path, device.name, status, device.kind, device.connected));
            }
            return items;
        }

        private static int compare (BluetoothDevice a, BluetoothDevice b) {
            int rank = (b.connected ? 2 : b.paired ? 1 : 0) - (a.connected ? 2 : a.paired ? 1 : 0);
            return rank != 0 ? rank : strcmp (a.name.casefold (), b.name.casefold ());
        }

        private static Json.Object row (string id, string title, string subtitle, string state,
            bool active) {
            var item = new Json.Object ();
            item.set_string_member ("id", id);
            item.set_string_member ("title", title);
            item.set_string_member ("subtitle", subtitle);
            item.set_string_member ("state", state);
            item.set_boolean_member ("active", active);
            return item;
        }

        private async void use (BluetoothDevice device) {
            var path = device.path;
            if (doing.lookup (path) != null && doing.lookup (path).has_suffix ("…")) {
                return;
            }
            try {
                if (device.connected) {
                    note (path, "Disconnecting…");
                    yield bluez.disconnect_device (path);
                } else {
                    if (!device.paired) {
                        note (path, "Pairing…");
                        yield bluez.pair (path);
                    }
                    note (path, "Connecting…");
                    yield bluez.connect_device (path);
                }
                doing.remove (path);
            } catch (Error error) {
                warning ("bluetooth: %s", error.message);
                doing.insert (path, "Failed");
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
            on_changed ();
        }

        private void on_changed () {
            if (settle == 0) {
                settle = Timeout.add (SETTLE_MS, read);
            }
        }

        private bool read () {
            settle = 0;
            var state = new Json.Object ();
            if (!bluez.present) {
                state.set_boolean_member ("visible", false);
                publish (state);
                return Source.REMOVE;
            }
            var devices = bluez.devices ();
            var names = follow_connections (devices);
            var text = bluez.powered ? (names != "" ? names : "On") : "Off";
            state.set_string_member ("text", text);
            state.set_string_member ("state",
                !bluez.powered ? "off" : names != "" ? "connected" : "on");
            // Popups show when this changes, which is when a device comes or goes.
            state.set_string_member ("key", events > 0 ? events.to_string () : "");
            state.set_string_member ("device", event_device);
            state.set_string_member ("event", event);

            Json.Array items;
            if (bluez.powered) {
                items = rows (devices, doing);
                if (bluez.discovering) {
                    items.add_object_element (row ("", "Looking for devices…", "", "", false));
                }
            } else {
                items = new Json.Array ();
                items.add_object_element (
                    row (POWER_ROW, "Bluetooth is off", "Click to turn it on", "off", false));
            }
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
                    record (device.name, "Connected");
                }
            }
            if (connected != null) {
                connected.foreach ((path, name) => {
                    if (!now.contains (path)) {
                        record (name, "Disconnected");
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
