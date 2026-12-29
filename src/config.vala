// Reads config.json. Every setting has a default, and a bad value falls back to it.
namespace Island {
    public class Config : Object {
        public int margin_top = 6;
        public string[] idle = { "workspaces", "clock", "tray", "unread", "quiet" };
        // Modules of the open island, placed into a grid in this order.
        public string[] expanded = {
            "clock", "date", "media", "volume", "brightness", "microphone", "output",
            "notifications", "dnd", "tray", "title"
        };
        // Modules whose changes show briefly in the pill.
        public string[] popups = {
            "volume", "brightness", "microphone", "media", "battery", "bluetooth", "wifi"
        };
        public int popup_ms = 1500;
        public int show_ms = 2000;
        // How wide a popup may grow before its text is cut off with an ellipsis.
        public int popup_width = 420;
        // The theme symbols come from. A small one saves memory; "" takes the system's.
        public string icon_theme = "Adwaita";
        // A name under /sys/class/backlight. Empty finds one.
        public string backlight = "";
        public int columns = 4;
        // The side of one grid cell and the space between cells, in pixels.
        public int cell_size = 76;
        public int gap = 8;
        // Connector names such as "eDP-1". Empty means every monitor.
        public string[] monitors = {};
        public bool auto_hide = false;
        // With auto-hide, stay out on a monitor that shows no window.
        public bool show_when_empty = true;
        // Blur what is behind the island, and how round that shape is when closed and when open.
        // The corners should match the pill's border-radius in style.css.
        public bool blur = true;
        public int blur_corner = 12;
        public int blur_corner_open = 18;
        // Zero means as wide as the idle pill.
        public int hotspot_width = 0;
        public int hotspot_height = 2;
        public int hide_delay_ms = 600;
        // An open island closes once the pointer has been away this long. Zero turns that off.
        public int close_delay_ms = 500;
        // Pages keep the grid's height instead of fitting their content.
        public bool fill_pages = false;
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
                        expanded = file.strings (key, expanded);
                        break;
                    case "popups":
                        popups = file.strings (key, popups);
                        break;
                    case "popup-ms":
                        popup_ms = (int) file.number (key, popup_ms, 200, 60000);
                        break;
                    case "show-ms":
                        show_ms = (int) file.number (key, show_ms, 200, 60000);
                        break;
                    case "popup-width":
                        popup_width = (int) file.number (key, popup_width, 100, 4000);
                        break;
                    case "icon-theme":
                        icon_theme = file.text (key, icon_theme);
                        break;
                    case "backlight":
                        backlight = file.text (key, backlight);
                        break;
                    case "columns":
                        columns = (int) file.number (key, columns, 1, 12);
                        break;
                    case "cell-size":
                        cell_size = (int) file.number (key, cell_size, 32, 400);
                        break;
                    case "gap":
                        gap = (int) file.number (key, gap, 0, 64);
                        break;
                    case "monitors":
                        monitors = file.strings (key, monitors);
                        break;
                    case "auto-hide":
                        auto_hide = file.boolean (key, auto_hide);
                        break;
                    case "blur":
                        blur = file.boolean (key, blur);
                        break;
                    case "blur-corner":
                        blur_corner = (int) file.number (key, blur_corner, 0, 500);
                        break;
                    case "blur-corner-open":
                        blur_corner_open = (int) file.number (key, blur_corner_open, 0, 500);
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
                    case "fill-pages":
                        fill_pages = file.boolean (key, fill_pages);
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
