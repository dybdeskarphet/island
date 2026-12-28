// The Wi-Fi service, spoken to over D-Bus.
namespace Island {
    public class WifiNetwork : Object {
        public string path = "";
        public string name = "";
        // "open", "psk" or "8021x".
        public string security = "";
        // In hundredths of a dBm.
        public int signal_level = -10000;
        public bool connected = false;
        // Where iwd keeps what it knows about it, empty if it is new.
        public string saved = "";
    }

    public class Iwd : Object {
        public signal void changed ();

        public IwdAgent agent { get; private set; default = new IwdAgent (); }

        private const string NAME = "net.connman.iwd";
        private const string DEVICE = "net.connman.iwd.Device";
        private const string STATION = "net.connman.iwd.Station";
        private const string NETWORK = "net.connman.iwd.Network";
        private const string AGENT_PATH = "/io/github/dybdeskarphet/island/agent";
        // Connecting includes the time taken to type a password.
        private const int TIMEOUT_MS = 120000;

        private DBusObjectManagerClient? manager = null;
        private DBusProxy? device = null;
        private DBusProxy? station = null;
        private uint registration = 0;
        private bool stopped = false;

        public bool present {
            get { return device != null; }
        }

        public bool powered {
            get { return flag (device, "Powered"); }
        }

        public bool scanning {
            get { return flag (station, "Scanning"); }
        }

        public async void connect_to_service () {
            try {
                manager = yield new DBusObjectManagerClient.for_bus (BusType.SYSTEM,
                    DBusObjectManagerClientFlags.DO_NOT_AUTO_START, NAME, "/", null);
                // A reload may have come while waiting.
                if (stopped) {
                    return;
                }
                registration = manager.connection.register_object (AGENT_PATH, agent);
            } catch (Error error) {
                warning ("wifi: %s", error.message);
                return;
            }
            manager.object_added.connect (on_objects_changed);
            manager.object_removed.connect (on_objects_changed);
            manager.interface_added.connect (on_interfaces_changed);
            manager.interface_removed.connect (on_interfaces_changed);
            manager.interface_proxy_properties_changed.connect (on_properties_changed);
            manager.notify["name-owner"].connect (on_owner_changed);
            on_owner_changed ();
        }

        // The agent's path must be free again for the island that follows a config reload.
        public void stop () {
            stopped = true;
            if (registration == 0) {
                return;
            }
            call.begin ("/net/connman/iwd", "net.connman.iwd.AgentManager", "UnregisterAgent",
                new Variant ("(o)", AGENT_PATH));
            manager.connection.unregister_object (registration);
            registration = 0;
        }

        // The networks in range, strongest and most likely first, as iwd orders them.
        public async List<WifiNetwork> networks () {
            var result = new List<WifiNetwork> ();
            if (station == null) {
                return result;
            }
            try {
                var reply = yield call (station.g_object_path, STATION, "GetOrderedNetworks");
                var list = reply.get_child_value (0);
                for (size_t i = 0; i < list.n_children (); i++) {
                    var entry = list.get_child_value (i);
                    var path = entry.get_child_value (0).get_string ();
                    var proxy = manager.get_interface (path, NETWORK) as DBusProxy;
                    if (proxy == null) {
                        continue;
                    }
                    var network = new WifiNetwork ();
                    network.path = path;
                    network.name = text (proxy, "Name");
                    network.security = text (proxy, "Type");
                    network.signal_level = entry.get_child_value (1).get_int16 ();
                    network.connected = flag (proxy, "Connected");
                    network.saved = text (proxy, "KnownNetwork");
                    result.append (network);
                }
            } catch (Error error) {
                warning ("wifi: %s", error.message);
            }
            return result;
        }

        public async void scan () throws Error {
            if (station != null && !scanning) {
                yield call (station.g_object_path, STATION, "Scan");
            }
        }

        public async void connect_network (string path) throws Error {
            yield call (path, NETWORK, "Connect");
        }

        public async void disconnect_network () throws Error {
            if (station != null) {
                yield call (station.g_object_path, STATION, "Disconnect");
            }
        }

        public async void forget (string saved) throws Error {
            yield call (saved, "net.connman.iwd.KnownNetwork", "Forget");
        }

        public async void set_powered (bool on) throws Error {
            if (device != null) {
                yield call (device.g_object_path, "org.freedesktop.DBus.Properties", "Set",
                    new Variant ("(ssv)", DEVICE, "Powered", new Variant.boolean (on)));
            }
        }

        private async Variant call (string path, string interface_name, string method,
            Variant? arguments = null) throws Error {
            if (manager == null) {
                throw new IOError.NOT_CONNECTED ("no Wi-Fi service");
            }
            return yield manager.connection.call (NAME, path, interface_name, method, arguments,
                null, DBusCallFlags.NONE, TIMEOUT_MS);
        }

        private void on_owner_changed () {
            if (manager.name_owner != null) {
                register_agent.begin ();
            }
            find_device ();
        }

        // Says that this program answers when a connection it asked for needs a password.
        private async void register_agent () {
            try {
                yield call ("/net/connman/iwd", "net.connman.iwd.AgentManager", "RegisterAgent",
                    new Variant ("(o)", AGENT_PATH));
            } catch (Error error) {
                warning ("wifi: %s", error.message);
            }
        }

        private void find_device () {
            device = null;
            station = null;
            foreach (var object in manager.get_objects ()) {
                var found = object.get_interface (DEVICE) as DBusProxy;
                if (found == null) {
                    continue;
                }
                var its_station = object.get_interface (STATION) as DBusProxy;
                // Prefer a card that is in use as a station.
                if (device == null || (station == null && its_station != null)) {
                    device = found;
                    station = its_station;
                }
            }
            changed ();
        }

        private void on_objects_changed (DBusObject object) {
            find_device ();
        }

        private void on_interfaces_changed (DBusObject object, DBusInterface added) {
            find_device ();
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
