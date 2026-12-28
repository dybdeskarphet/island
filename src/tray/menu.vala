// The menu of one tray icon, a level at a time, read over com.canonical.dbusmenu.
namespace Island {
    public class TrayEntry {
        public int id;
        public string label;
        // "item", "submenu", "separator", "check" or "radio".
        public string kind;
        public bool on;
        public bool enabled;
    }

    public class TrayMenu : Object {
        private const string INTERFACE = "com.canonical.dbusmenu";

        public signal void changed ();

        public string app { get; private set; default = ""; }
        public List<TrayEntry> entries;
        // False until the application has said what is in the level being shown.
        public bool loaded { get; private set; default = false; }

        private DBusConnection? bus = null;
        private string bus_name = "";
        private string path = "";
        private uint subscription = 0;
        private uint pending = 0;
        // Grows each time the menu is left, so that a late answer is known to be for another.
        // Applications often share a path, which can't tell them apart.
        private uint generation = 0;
        // Which icon's menu this is.
        private string key = "";
        // The submenus gone into, outermost first.
        private int[] parents = {};
        private string[] names = {};

        // The name of the submenu being shown, or "" at the top.
        public string parent_name {
            owned get { return names.length > 0 ? names[names.length - 1] : ""; }
        }

        public void open (DBusConnection bus, TrayItem item) {
            close ();
            this.bus = bus;
            bus_name = item.bus_name;
            path = item.menu_path;
            app = item.title;
            key = item.key;
            subscription = bus.signal_subscribe (bus_name, INTERFACE, null, path, null,
                DBusSignalFlags.NONE, on_signal);
            load.begin (true);
        }

        // Called once nobody looks. The bus outlives this, so the subscription has to be removed
        // by hand, and an application that keeps changing its menu is no longer read.
        public void close () {
            if (subscription != 0) {
                bus.signal_unsubscribe (subscription);
                subscription = 0;
            }
            if (pending != 0) {
                Source.remove (pending);
                pending = 0;
            }
            loaded = false;
            generation++;
            parents = {};
            names = {};
            entries = new List<TrayEntry> ();
            key = "";
            path = "";
            changed ();
        }

        // The icon is gone, and its menu with it.
        public void forget (string gone) {
            if (gone == key) {
                close ();
                loaded = true;
                changed ();
            }
        }

        public void enter (TrayEntry entry) {
            parents += entry.id;
            names += entry.label;
            load.begin (true);
        }

        public void back () {
            if (parents.length > 0) {
                parents.resize (parents.length - 1);
                names.resize (names.length - 1);
                load.begin (true);
            }
        }

        public void click (int id) {
            if (path != "") {
                send.begin ("Event", new Variant ("(isvu)", id, "clicked",
                    new Variant.int32 (0), (uint32) (get_real_time () / 1000000)));
            }
        }

        private async void send (string method, Variant arguments) {
            try {
                yield bus.call (bus_name, path, INTERFACE, method, arguments, null,
                    DBusCallFlags.NONE, -1);
            } catch (Error error) {
                debug ("tray menu: %s: %s", method, error.message);
            }
        }

        // Several changes often arrive together, and one reading answers them all.
        private void on_signal () {
            if (pending == 0) {
                pending = Idle.add (() => {
                    pending = 0;
                    load.begin (false);
                    return Source.REMOVE;
                });
            }
        }

        // "asked" is true when the user asked to see this level, rather than it having changed.
        private async void load (bool asked) {
            if (path == "") {
                return;
            }
            var wanted_by = generation;
            int parent = parents.length > 0 ? parents[parents.length - 1] : 0;
            if (asked) {
                // Some applications only fill a menu in once told that it is about to show. Telling
                // them on every change too would have some change it again, without end.
                yield send ("AboutToShow", new Variant ("(i)", parent));
            }
            if (wanted_by != generation) {
                return;
            }
            try {
                string[] wanted = { "label", "enabled", "visible", "type", "toggle-type",
                    "toggle-state", "children-display" };
                var reply = yield bus.call (bus_name, path, INTERFACE, "GetLayout",
                    new Variant ("(ii^as)", parent, 1, wanted),
                    new VariantType ("(u(ia{sv}av))"), DBusCallFlags.NONE, -1);
                if (wanted_by != generation) {
                    return;
                }
                read (reply.get_child_value (1).get_child_value (2));
            } catch (Error error) {
                warning ("tray menu: %s", error.message);
                if (wanted_by != generation) {
                    return;
                }
                entries = new List<TrayEntry> ();
            }
            loaded = true;
            changed ();
        }

        private void read (Variant children) {
            entries = new List<TrayEntry> ();
            for (size_t i = 0; i < children.n_children (); i++) {
                var node = children.get_child_value (i).get_variant ();
                // The reply's type only says that each child is something.
                if (!node.is_of_type (new VariantType ("(ia{sv}av)"))) {
                    continue;
                }
                var values = node.get_child_value (1);
                if (!flag (values, "visible")) {
                    continue;
                }
                var entry = new TrayEntry ();
                entry.id = node.get_child_value (0).get_int32 ();
                entry.label = without_mnemonic (text (values, "label"));
                entry.enabled = flag (values, "enabled");
                var toggle = text (values, "toggle-type");
                entry.kind = text (values, "type") == "separator" ? "separator"
                    : text (values, "children-display") == "submenu" ? "submenu"
                    : toggle == "checkmark" ? "check" : toggle == "radio" ? "radio" : "item";
                var state = values.lookup_value ("toggle-state", VariantType.INT32);
                entry.on = state != null && state.get_int32 () == 1;
                entries.append ((owned) entry);
            }
        }

        // "_Quit" underlines the Q in other bars; "__" is a real underscore.
        public static string without_mnemonic (string label) {
            string[] clean = {};
            foreach (unowned string part in label.split ("__")) {
                clean += part.replace ("_", "");
            }
            return string.joinv ("_", clean);
        }

        private static string text (Variant values, string name) {
            var value = values.lookup_value (name, VariantType.STRING);
            return value != null ? value.get_string () : "";
        }

        // Both "visible" and "enabled" are true unless said otherwise.
        private static bool flag (Variant values, string name) {
            var value = values.lookup_value (name, VariantType.BOOLEAN);
            return value == null || value.get_boolean ();
        }
    }
}
