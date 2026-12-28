// The list of tray icons that applications register with. Whoever owns the name keeps it, so
// the island only answers while no other bar does.
namespace Island {
    [DBus (name = "org.kde.StatusNotifierWatcher")]
    public class TrayWatcher : Object {
        public signal void status_notifier_item_registered (string service);
        public signal void status_notifier_item_unregistered (string service);
        public signal void status_notifier_host_registered ();

        private GenericArray<string> items = new GenericArray<string> ();
        private HashTable<string, uint> watches =
            new HashTable<string, uint> (str_hash, str_equal);
        private DBusConnection connection;

        [DBus (visible = false)]
        public TrayWatcher (DBusConnection connection) {
            this.connection = connection;
        }

        public string[] registered_status_notifier_items {
            owned get { return items.data; }
        }

        public bool is_status_notifier_host_registered {
            get { return true; }
        }

        public int protocol_version {
            get { return 0; }
        }

        // Takes a bus name, or an object path on the caller's own connection.
        public void register_status_notifier_item (string service, BusName sender)
            throws DBusError, IOError {
            var name = service.has_prefix ("/") ? (string) sender : service;
            var path = service.has_prefix ("/") ? service : "/StatusNotifierItem";
            var item = name + path;
            if (!TrayItem.is_address (item)) {
                throw new DBusError.INVALID_ARGS ("not a bus name or object path: %s", service);
            }
            if (items.find_with_equal_func (item, str_equal)) {
                return;
            }
            items.add (item);
            watches.insert (item, Bus.watch_name_on_connection (connection, name,
                BusNameWatcherFlags.NONE, null, (bus, gone) => forget (gone)));
            status_notifier_item_registered (item);
        }

        public void register_status_notifier_host (string service) throws DBusError, IOError {
            status_notifier_host_registered ();
        }

        private void forget (string name) {
            for (int i = (int) items.length - 1; i >= 0; i--) {
                var item = items.get (i);
                if (item.has_prefix (name + "/")) {
                    Bus.unwatch_name (watches.lookup (item));
                    watches.remove (item);
                    items.remove_index (i);
                    status_notifier_item_unregistered (item);
                }
            }
        }
    }
}
