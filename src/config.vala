// Reads config.json. Every setting has a default, and a bad value falls back to it.
namespace Island {
    // Module names shown next to each other in the expanded view.
    public class Row : Object {
        public string[] names;

        public Row (string[] names) {
            this.names = names;
        }
    }

    public class Config : Object {
        public int margin_top = 6;
        public string[] idle = { "workspaces", "clock" };
        public Row[] expanded = { new Row ({ "clock", "date" }), new Row ({ "title" }) };
        // Connector names such as "eDP-1". Empty means every monitor.
        public string[] monitors = {};
        public bool auto_hide = false;
        // With auto-hide, stay out on a monitor that shows no window.
        public bool show_when_empty = true;
        // Zero means as wide as the idle pill.
        public int hotspot_width = 0;
        public int hotspot_height = 2;
        public int hide_delay_ms = 600;
        // An open island closes once the pointer has been away this long. Zero turns that off.
        public int close_delay_ms = 500;
        public double stiffness = 300;
        public double damping = 26;
        // Settings of built-in modules and definitions of the user's own, by name.
        public HashTable<string, Settings> modules =
            new HashTable<string, Settings> (str_hash, str_equal);

        // Returns null if the file exists but isn't a JSON object, so a reload keeps the old one.
        public static Config? load (string path) {
            var config = new Config ();
            if (!FileUtils.test (path, FileTest.EXISTS)) {
                return config;
            }

            var parser = new Json.Parser ();
            try {
                parser.load_from_file (path);
            } catch (Error error) {
                warning ("%s: %s", path, error.message);
                return null;
            }

            var root = parser.get_root ();
            if (root == null || root.get_node_type () != Json.NodeType.OBJECT) {
                warning ("%s: expected a JSON object", path);
                return null;
            }
            config.read (new Settings (root.get_object ()));
            return config;
        }

        private void read (Settings file) {
            foreach (unowned string key in file.keys ()) {
                switch (key) {
                    case "margin-top":
                        margin_top = (int) file.number (key, margin_top, 0, 200);
                        break;
                    case "idle":
                        idle = file.strings (key, idle);
                        break;
                    case "expanded":
                        read_rows (file.elements (key));
                        break;
                    case "monitors":
                        monitors = file.strings (key, monitors);
                        break;
                    case "auto-hide":
                        auto_hide = file.boolean (key, auto_hide);
                        break;
                    case "show-when-empty":
                        show_when_empty = file.boolean (key, show_when_empty);
                        break;
                    case "hotspot-width":
                        hotspot_width = (int) file.number (key, hotspot_width, 0, 10000);
                        break;
                    case "hotspot-height":
                        hotspot_height = (int) file.number (key, hotspot_height, 1, 100);
                        break;
                    case "hide-delay-ms":
                        hide_delay_ms = (int) file.number (key, hide_delay_ms, 0, 60000);
                        break;
                    case "close-delay-ms":
                        close_delay_ms = (int) file.number (key, close_delay_ms, 0, 60000);
                        break;
                    case "animation":
                        read_animation (file.child (key));
                        break;
                    case "modules":
                        read_modules (file.child (key));
                        break;
                    default:
                        warning ("config: unknown setting \"%s\"", key);
                        break;
                }
            }
        }

        // Each entry is a list of names, or a single name for a row of its own.
        private void read_rows (List<weak Json.Node> entries) {
            Row[] rows = {};
            foreach (var entry in entries) {
                if (entry.get_node_type () == Json.NodeType.ARRAY) {
                    string[] names = {};
                    foreach (var name in entry.get_array ().get_elements ()) {
                        names += name.get_string () ?? "";
                    }
                    rows += new Row (names);
                } else if (entry.get_node_type () == Json.NodeType.VALUE) {
                    rows += new Row ({ entry.get_string () ?? "" });
                } else {
                    warning ("config: \"expanded\" takes names and lists of names");
                }
            }
            if (rows.length > 0) {
                expanded = rows;
            }
        }

        private void read_animation (Settings? animation) {
            if (animation == null) {
                return;
            }
            // The limits keep the spring's fixed time step stable.
            stiffness = animation.number ("stiffness", stiffness, 1, 2000);
            damping = animation.number ("damping", damping, 1, 100);
        }

        private void read_modules (Settings? all) {
            if (all == null) {
                return;
            }
            foreach (unowned string name in all.keys ()) {
                var settings = all.child (name);
                if (settings != null) {
                    modules.insert (name, settings);
                }
            }
        }
    }
}
