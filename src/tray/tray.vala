// The tray icons applications have registered. One for the whole program, so that reloading the
// settings doesn't make applications register again.
namespace Island {
    public class Tray : Object {
        private const string BUS_NAME = "org.kde.StatusNotifierWatcher";
        private const string BUS_PATH = "/StatusNotifierWatcher";

        public signal void changed ();

        public TrayMenu menu { get; private set; default = new TrayMenu (); }
        public List<TrayItem> items;

        private DBusConnection? bus = null;
        private TrayWatcher? watcher = null;
        private bool started = false;

        // Nothing happens until something wants the tray.
        public void start () {
            if (!started) {
                started = true;
                connect_bus.begin ();
            }
        }

        public TrayItem? find (string key) {
            foreach (unowned TrayItem item in items) {
                if (item.key == key) {
                    return item;
                }
            }
            return null;
        }

        public void open_menu (string key) {
            var item = find (key);
            if (item != null && item.menu_path != "") {
                menu.open (bus, item);
            }
        }

        private async void connect_bus () {
            try {
                bus = yield Bus.get (BusType.SESSION);
                watcher = new TrayWatcher (bus);
                bus.register_object (BUS_PATH, watcher);
            } catch (Error error) {
                warning ("tray: %s", error.message);
                return;
            }
            // Queued behind another bar's, and takes over when that one goes.
            Bus.own_name_on_connection (bus, BUS_NAME, BusNameOwnerFlags.NONE);
            bus.signal_subscribe (BUS_NAME, BUS_NAME, null, BUS_PATH, null,
                DBusSignalFlags.NONE, on_watcher_signal);
            Bus.watch_name_on_connection (bus, BUS_NAME, BusNameWatcherFlags.NONE,
                () => join.begin (), () => clear ());
        }

        // Says that there is something to show icons on, and asks what there is already.
        private async void join () {
            clear ();
            try {
                yield bus.call (BUS_NAME, BUS_PATH, BUS_NAME, "RegisterStatusNotifierHost",
                    new Variant ("(s)", bus.unique_name), null, DBusCallFlags.NONE, -1);
                var reply = yield bus.call (BUS_NAME, BUS_PATH,
                    "org.freedesktop.DBus.Properties", "Get",
                    new Variant ("(ss)", BUS_NAME, "RegisteredStatusNotifierItems"),
                    new VariantType ("(v)"), DBusCallFlags.NONE, -1);
                foreach (unowned string key in reply.get_child_value (0).get_variant ()
                    .get_strv ()) {
                    add (key);
                }
            } catch (Error error) {
                warning ("tray: %s", error.message);
            }
        }

        private void on_watcher_signal (DBusConnection connection, string? sender, string path,
            string interface_name, string signal_name, Variant arguments) {
            if (signal_name == "StatusNotifierItemRegistered") {
                add (arguments.get_child_value (0).get_string ());
            } else if (signal_name == "StatusNotifierItemUnregistered") {
                remove (arguments.get_child_value (0).get_string ());
            }
        }

        private void add (string key) {
            // The list may be another program's, so nothing in it is taken on trust.
            if (find (key) != null || !TrayItem.is_address (key)) {
                return;
            }
            var item = new TrayItem (bus, key);
            item.changed.connect (forward);
            items.append (item);
        }

        private void remove (string key) {
            var item = find (key);
            if (item == null) {
                return;
            }
            item.changed.disconnect (forward);
            item.close ();
            items.remove (item);
            menu.forget (key);
            changed ();
        }

        private void clear () {
            while (items != null) {
                remove (items.data.key);
            }
        }

        private void forward () {
            changed ();
        }
    }
}
