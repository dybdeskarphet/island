// The Bluetooth service, spoken to over D-Bus. Everything is asynchronous: pairing can take long.
namespace Island {
    public class BluetoothDevice : Object {
        public string path = "";
        public string name = "";
        // What kind of thing it is, such as "audio-headset".
        public string kind = "";
        public bool paired = false;
        public bool connected = false;
        // Below zero if it doesn't report one.
        public int battery = -1;
    }

    public class Bluez : Object {
        public signal void changed ();

        private const string NAME = "org.bluez";
        private const string ADAPTER = "org.bluez.Adapter1";
        private const string DEVICE = "org.bluez.Device1";
        // Pairing waits for the other device.
        private const int TIMEOUT_MS = 60000;

        private DBusObjectManagerClient? manager = null;
        private DBusProxy? adapter = null;

        public bool present {
            get { return adapter != null; }
        }

        public bool powered {
            get { return flag (adapter, "Powered"); }
        }

        public bool discovering {
            get { return flag (adapter, "Discovering"); }
        }

        public async void connect_to_service () {
            try {
                manager = yield new DBusObjectManagerClient.for_bus (BusType.SYSTEM,
                    DBusObjectManagerClientFlags.DO_NOT_AUTO_START, NAME, "/", null);
            } catch (Error error) {
                warning ("bluetooth: %s", error.message);
                return;
            }
            manager.object_added.connect (on_objects_changed);
            manager.object_removed.connect (on_objects_changed);
            manager.interface_added.connect (on_interfaces_changed);
            manager.interface_removed.connect (on_interfaces_changed);
            manager.interface_proxy_properties_changed.connect (on_properties_changed);
            manager.notify["name-owner"].connect (find_adapter);
            find_adapter ();
        }

        public List<BluetoothDevice> devices () {
            var result = new List<BluetoothDevice> ();
            if (manager == null) {
                return result;
            }
            foreach (var object in manager.get_objects ()) {
                var proxy = object.get_interface (DEVICE) as DBusProxy;
                if (proxy == null) {
                    continue;
                }
                var device = new BluetoothDevice ();
                device.path = object.get_object_path ();
                device.name = text (proxy, "Name");
                device.kind = text (proxy, "Icon");
                device.paired = flag (proxy, "Paired");
                device.connected = flag (proxy, "Connected");
                var battery = object.get_interface ("org.bluez.Battery1") as DBusProxy;
                var charge = battery != null ? battery.get_cached_property ("Percentage") : null;
                if (charge != null) {
                    device.battery = charge.get_byte ();
                }
                result.append (device);
            }
            return result;
        }

        public async void set_powered (bool on) throws Error {
            yield set_property_of (adapter_path (), ADAPTER, "Powered", new Variant.boolean (on));
        }

        public async void set_discovering (bool on) throws Error {
            yield call (adapter_path (), ADAPTER, on ? "StartDiscovery" : "StopDiscovery");
        }

        // Unpairs it and drops it from the list.
        public async void remove (string path) throws Error {
            yield call (adapter_path (), ADAPTER, "RemoveDevice",
                new Variant ("(o)", path));
        }

        public async void connect_device (string path) throws Error {
            yield call (path, DEVICE, "Connect");
        }

        public async void disconnect_device (string path) throws Error {
            yield call (path, DEVICE, "Disconnect");
        }

        // Without an agent of our own, this pairs what needs no code, such as headphones.
        public async void pair (string path) throws Error {
            yield call (path, DEVICE, "Pair");
            yield set_property_of (path, DEVICE, "Trusted", new Variant.boolean (true));
        }

        private string adapter_path () {
            return adapter != null ? adapter.g_object_path : "/";
        }

        private async void call (string path, string interface_name, string method,
            Variant? arguments = null) throws Error {
            if (manager == null) {
                throw new IOError.NOT_CONNECTED ("no Bluetooth service");
            }
            yield manager.connection.call (NAME, path, interface_name, method, arguments, null,
                DBusCallFlags.NONE, TIMEOUT_MS);
        }

        private async void set_property_of (string path, string interface_name, string name,
            Variant value) throws Error {
            yield call (path, "org.freedesktop.DBus.Properties", "Set",
                new Variant ("(ssv)", interface_name, name, value));
        }

        private void find_adapter () {
            adapter = null;
            foreach (var object in manager.get_objects ()) {
                var proxy = object.get_interface (ADAPTER) as DBusProxy;
                // With several adapters, the first by name, which is the built-in one as a rule.
                if (proxy != null && (adapter == null
                    || strcmp (proxy.g_object_path, adapter.g_object_path) < 0)) {
                    adapter = proxy;
                }
            }
            changed ();
        }

        private void on_objects_changed (DBusObject object) {
            find_adapter ();
        }

        private void on_interfaces_changed (DBusObject object, DBusInterface added) {
            find_adapter ();
        }

        private void on_properties_changed (DBusObjectProxy object, DBusProxy proxy,
            Variant properties, string[] invalidated) {
            changed ();
        }

        private static string text (DBusProxy proxy, string name) {
            var value = proxy.get_cached_property (name);
            return value != null ? value.get_string () : "";
        }

        private static bool flag (DBusProxy? proxy, string name) {
            var value = proxy != null ? proxy.get_cached_property (name) : null;
            return value != null && value.get_boolean ();
        }
    }
}
