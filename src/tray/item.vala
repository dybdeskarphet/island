// One application's tray icon, as its StatusNotifierItem describes it.
namespace Island {
    public class TrayItem : Object {
        private const string INTERFACE = "org.kde.StatusNotifierItem";
        // Where libappindicator puts its items, which only have a menu.
        private const string APPINDICATOR = "/org/ayatana/NotificationItem/";
        // Of the sizes an application sends, the smallest that stays sharp.
        private const int SHARP = 48;

        public signal void changed ();

        public string key { get; construct; }
        public string bus_name { get; private set; }
        public string title { get; private set; default = ""; }
        // A file, an icon's name or a picture in memory, as a card takes it.
        public string picture { get; private set; default = ""; }
        public string status { get; private set; default = ""; }
        // Empty without a menu.
        public string menu_path { get; private set; default = ""; }
        public bool menu_only { get; private set; default = false; }
        // False until it has answered.
        public bool ready { get; private set; default = false; }

        private DBusConnection bus;
        private string path;
        private uint subscription = 0;
        private uint pending = 0;
        private Bytes? pixels = null;

        public TrayItem (DBusConnection bus, string key) {
            Object (key: key);
            this.bus = bus;
            int slash = key.index_of_char ('/');
            bus_name = slash < 0 ? key : key.substring (0, slash);
            path = slash < 0 ? "/StatusNotifierItem" : key.substring (slash);
            // Applications announce changes with signals of their own, one for each thing.
            subscription = bus.signal_subscribe (bus_name, INTERFACE, null, path, null,
                DBusSignalFlags.NONE, on_signal);
            read.begin ();
        }

        // The bus outlives this, so the subscription has to be removed by hand.
        public void close () {
            if (subscription != 0) {
                bus.signal_unsubscribe (subscription);
                subscription = 0;
            }
            if (pending != 0) {
                Source.remove (pending);
                pending = 0;
            }
            Pictures.drop (picture);
        }

        public async void activate () {
            try {
                yield call ("Activate", new Variant ("(ii)", 0, 0));
            } catch (Error error) {
                // It has no click of its own, so its menu is what a click means from now on.
                if (menu_path != "") {
                    menu_only = true;
                    changed ();
                }
            }
        }

        // For an application that draws its own menu.
        public void context () {
            send.begin ("ContextMenu", new Variant ("(ii)", 0, 0));
        }

        public void secondary () {
            send.begin ("SecondaryActivate", new Variant ("(ii)", 0, 0));
        }

        public void scroll (int delta) {
            send.begin ("Scroll", new Variant ("(is)", delta, "vertical"));
        }

        private async void send (string method, Variant arguments) {
            try {
                yield call (method, arguments);
            } catch (Error error) {
                debug ("tray: %s: %s", method, error.message);
            }
        }

        private async void call (string method, Variant arguments) throws Error {
            yield bus.call (bus_name, path, INTERFACE, method, arguments, null,
                DBusCallFlags.NONE, -1);
        }

        // Several signals often arrive together, and one reading answers them all.
        private void on_signal () {
            if (pending == 0) {
                pending = Idle.add (() => {
                    pending = 0;
                    read.begin ();
                    return Source.REMOVE;
                });
            }
        }

        private async void read () {
            try {
                var reply = yield bus.call (bus_name, path, "org.freedesktop.DBus.Properties",
                    "GetAll", new Variant ("(s)", INTERFACE), new VariantType ("(a{sv})"),
                    DBusCallFlags.NONE, -1);
                if (subscription != 0) {
                    apply (reply.get_child_value (0));
                    ready = true;
                    changed ();
                }
            } catch (Error error) {
                debug ("tray: %s: %s", key, error.message);
            }
        }

        private void apply (Variant values) {
            status = text (values, "Status");
            var tooltip = values.lookup_value ("ToolTip", new VariantType ("(sa(iiay)ss)"));
            var heading = tooltip != null ? tooltip.get_child_value (2).get_string () : "";
            title = heading != "" ? heading : text (values, "Title") != ""
                ? text (values, "Title") : text (values, "Id");
            var menu = values.lookup_value ("Menu", VariantType.OBJECT_PATH);
            // Applications without a menu name one of these.
            menu_path = menu != null && menu.get_string () != "/NO_DBUSMENU"
                && menu.get_string () != "/" ? menu.get_string () : "";
            var flag = values.lookup_value ("ItemIsMenu", VariantType.BOOLEAN);
            menu_only = menu_only || (menu_path != ""
                && ((flag != null && flag.get_boolean ()) || path.has_prefix (APPINDICATOR)));

            var prefix = status == "NeedsAttention" ? "Attention" : "";
            var name = text (values, prefix + "IconName");
            if (name == "" && prefix != "") {
                prefix = "";
                name = text (values, "IconName");
            }
            if (name != "") {
                show_name (name, text (values, "IconThemePath"));
            } else {
                show_pixels (values.lookup_value (prefix + "IconPixmap",
                    new VariantType ("a(iiay)")));
            }
        }

        // Some applications keep their icons in a folder of their own.
        private void show_name (string name, string folder) {
            var next = name;
            if (folder != "" && !("/" in name)) {
                string[] roots = { folder, Path.build_filename (folder, "hicolor") };
                foreach (unowned string root in roots) {
                    foreach (unowned string type in new string[] { ".svg", ".png" }) {
                        var file = Path.build_filename (root, name + type);
                        if (FileUtils.test (file, FileTest.EXISTS)) {
                            next = file;
                        }
                    }
                }
            }
            replace_picture (next, null);
        }

        // Pixels come as ARGB bytes, in several sizes.
        private void show_pixels (Variant? sizes) {
            int width = 0, height = 0;
            Variant? best = null;
            for (size_t i = 0; sizes != null && i < sizes.n_children (); i++) {
                var size = sizes.get_child_value (i);
                int across = size.get_child_value (0).get_int32 ();
                if (best == null || (width < SHARP ? across > width
                    : across >= SHARP && across < width)) {
                    width = across;
                    height = size.get_child_value (1).get_int32 ();
                    best = size.get_child_value (2);
                }
            }
            var data = best != null ? best.get_data_as_bytes () : null;
            if (data == null || width < 1 || height < 1 || data.get_size () < width * height * 4) {
                replace_picture ("", null);
                return;
            }
            if (pixels != null && pixels.compare (data) == 0) {
                return;
            }
            var texture = new Gdk.MemoryTexture (width, height, Gdk.MemoryFormat.A8R8G8B8,
                data, width * 4);
            replace_picture (Pictures.keep (texture), data);
        }

        private void replace_picture (string next, Bytes? data) {
            if (next != picture) {
                Pictures.drop (picture);
                picture = next;
            }
            pixels = data;
        }

        private static string text (Variant values, string name) {
            var value = values.lookup_value (name, VariantType.STRING);
            return value != null ? value.get_string () : "";
        }
    }
}
