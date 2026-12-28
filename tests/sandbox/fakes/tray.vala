// Two pretend tray icons: one with a menu and its own pixels, one that only takes clicks. Prints
// what is asked of them.
public struct Pixmap {
    public int width;
    public int height;
    public uint8[] data;
}

[DBus (name = "org.kde.StatusNotifierItem")]
public class Item : Object {
    private string name;
    private string icon;
    private ObjectPath menu_path;

    [DBus (visible = false)]
    public Item (string name, string icon, string menu) {
        this.name = name;
        this.icon = icon;
        menu_path = new ObjectPath (menu);
    }

    public string id { owned get { return name; } }
    public string title { owned get { return name; } }
    public string status { owned get { return "Active"; } }
    public string icon_name { owned get { return icon; } }
    public ObjectPath menu { owned get { return menu_path; } }
    public bool item_is_menu { get { return false; } }

    // An orange square, for the item that names no icon.
    public Pixmap[] icon_pixmap {
        owned get {
            var data = new uint8[32 * 32 * 4];
            for (int i = 0; i < data.length; i += 4) {
                data[i] = 255;
                data[i + 1] = 240;
                data[i + 2] = 140;
                data[i + 3] = 20;
            }
            return icon == "" ? new Pixmap[] { Pixmap () {
                width = 32, height = 32, data = data } } : new Pixmap[0];
        }
    }

    public void activate (int x, int y) throws Error {
        print ("activate %s\n", name);
    }

    public void context_menu (int x, int y) throws Error {
        print ("context %s\n", name);
    }

    public void secondary_activate (int x, int y) throws Error {
        print ("secondary %s\n", name);
    }

    public void scroll (int delta, string orientation) throws Error {
        print ("scroll %s %d\n", name, delta);
    }
}

public struct Node {
    public int id;
    public HashTable<string, Variant> properties;
    public Variant[] children;
}

[DBus (name = "com.canonical.dbusmenu")]
public class Menu : Object {
    public void get_layout (int parent, int depth, string[] names, out uint revision,
        out Node layout) throws Error {
        revision = 1;
        Variant[] children = {};
        if (parent == 0) {
            children += entry (1, "_Open window", null, null);
            children += entry (2, "Notifications", "checkmark", null);
            children += entry (3, "", null, "separator");
            children += entry (4, "More", null, null, true);
            children += entry (5, "Greyed out", null, null, false, false);
            children += entry (6, "Quit", null, null);
            // Not a menu entry at all, which the reply's type allows.
            children += new Variant.string ("nonsense");
        } else {
            children += entry (41, "Deeper thing", null, null);
        }
        layout = Node () {
            id = parent, properties = new HashTable<string, Variant> (str_hash, str_equal),
            children = children
        };
    }

    public bool about_to_show (int id) throws Error {
        return false;
    }

    public void event (int id, string name, Variant data, uint timestamp) throws Error {
        print ("event %d %s\n", id, name);
    }

    private static Variant entry (int id, string label, string? toggle, string? type,
        bool submenu = false, bool enabled = true) {
        var values = new VariantBuilder (new VariantType ("a{sv}"));
        values.add ("{sv}", "label", new Variant.string (label));
        values.add ("{sv}", "enabled", new Variant.boolean (enabled));
        if (toggle != null) {
            values.add ("{sv}", "toggle-type", new Variant.string (toggle));
            values.add ("{sv}", "toggle-state", new Variant.int32 (1));
        }
        if (type != null) {
            values.add ("{sv}", "type", new Variant.string (type));
        }
        if (submenu) {
            values.add ("{sv}", "children-display", new Variant.string ("submenu"));
        }
        Variant[] none = {};
        return new Variant ("(i@a{sv}@av)", id, values.end (),
            new Variant.array (VariantType.VARIANT, none));
    }
}

int main () {
    var loop = new MainLoop ();
    try {
        var bus = Bus.get_sync (BusType.SESSION);
        bus.register_object ("/StatusNotifierItem",
            new Item ("Chat", "", "/Menu"));
        bus.register_object ("/Second", new Item ("Player", "audio-x-generic-symbolic", "/"));
        bus.register_object ("/Menu", new Menu ());
        Bus.watch_name_on_connection (bus, "org.kde.StatusNotifierWatcher",
            BusNameWatcherFlags.NONE, () => {
                foreach (unowned string path in new string[] {
                    "/StatusNotifierItem", "/Second", "not a name", "//" }) {
                    bus.call.begin ("org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher",
                        "org.kde.StatusNotifierWatcher", "RegisterStatusNotifierItem",
                        new Variant ("(s)", path), null, DBusCallFlags.NONE, -1, null);
                }
            });
    } catch (Error error) {
        printerr ("%s\n", error.message);
        return 1;
    }
    loop.run ();
    return 0;
}
