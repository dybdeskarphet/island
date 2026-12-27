// Reads config.json. Every setting has a default, and a bad value falls back to it.
namespace Island {
    public class Config : Object {
        public int margin_top = 6;
        public string[] idle = { "workspaces", "clock" };
        public string[] expanded = { "clock", "date", "title" };
        // Connector names such as "eDP-1". Empty means every monitor.
        public string[] monitors = {};
        public bool auto_hide = false;
        // With auto-hide, stay out on a monitor that shows no window.
        public bool show_when_empty = true;
        // Zero means as wide as the idle pill.
        public int hotspot_width = 0;
        public int hotspot_height = 2;
        public int hide_delay_ms = 600;
        public string clock_format = "%H:%M";
        public string date_format = "%A %e %B";
        public double stiffness = 300;
        public double damping = 26;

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
            config.read (root.get_object ());
            return config;
        }

        private void read (Json.Object object) {
            foreach (unowned string key in object.get_members ()) {
                var node = object.get_member (key);
                switch (key) {
                    case "margin-top":
                        margin_top = (int) number (key, node, margin_top, 0, 200);
                        break;
                    case "idle":
                        idle = strings (key, node, idle);
                        break;
                    case "expanded":
                        expanded = strings (key, node, expanded);
                        break;
                    case "monitors":
                        monitors = strings (key, node, monitors);
                        break;
                    case "auto-hide":
                        auto_hide = boolean (key, node, auto_hide);
                        break;
                    case "show-when-empty":
                        show_when_empty = boolean (key, node, show_when_empty);
                        break;
                    case "hotspot-width":
                        hotspot_width = (int) number (key, node, hotspot_width, 0, 10000);
                        break;
                    case "hotspot-height":
                        hotspot_height = (int) number (key, node, hotspot_height, 1, 100);
                        break;
                    case "hide-delay-ms":
                        hide_delay_ms = (int) number (key, node, hide_delay_ms, 0, 60000);
                        break;
                    case "clock-format":
                        clock_format = text (key, node, clock_format);
                        break;
                    case "date-format":
                        date_format = text (key, node, date_format);
                        break;
                    case "animation":
                        read_animation (node);
                        break;
                    default:
                        warning ("config: unknown setting \"%s\"", key);
                        break;
                }
            }
        }

        private void read_animation (Json.Node node) {
            if (node.get_node_type () != Json.NodeType.OBJECT) {
                warning ("config: \"animation\" must be an object");
                return;
            }
            var object = node.get_object ();
            // The limits keep the spring's fixed time step stable.
            if (object.has_member ("stiffness")) {
                stiffness = number (
                    "stiffness", object.get_member ("stiffness"), stiffness, 1, 2000);
            }
            if (object.has_member ("damping")) {
                damping = number ("damping", object.get_member ("damping"), damping, 1, 100);
            }
        }

        private double number (string key, Json.Node node, double fallback, double min,
            double max) {
            bool is_number = node.get_node_type () == Json.NodeType.VALUE
                && (node.get_value_type () == typeof (int64)
                    || node.get_value_type () == typeof (double));
            if (is_number) {
                double value = node.get_value_type () == typeof (int64)
                    ? (double) node.get_int ()
                    : node.get_double ();
                if (value >= min && value <= max) {
                    return value;
                }
            }
            warning ("config: \"%s\" must be a number from %g to %g", key, min, max);
            return fallback;
        }

        private bool boolean (string key, Json.Node node, bool fallback) {
            if (node.get_node_type () == Json.NodeType.VALUE
                && node.get_value_type () == typeof (bool)) {
                return node.get_boolean ();
            }
            warning ("config: \"%s\" must be true or false", key);
            return fallback;
        }

        private string text (string key, Json.Node node, string fallback) {
            if (node.get_node_type () == Json.NodeType.VALUE
                && node.get_value_type () == typeof (string)) {
                return node.get_string ();
            }
            warning ("config: \"%s\" must be a string", key);
            return fallback;
        }

        private string[] strings (string key, Json.Node node, string[] fallback) {
            if (node.get_node_type () != Json.NodeType.ARRAY) {
                warning ("config: \"%s\" must be a list of strings", key);
                return fallback;
            }
            string[] result = {};
            foreach (var element in node.get_array ().get_elements ()) {
                if (element.get_node_type () != Json.NodeType.VALUE
                    || element.get_value_type () != typeof (string)) {
                    warning ("config: \"%s\" must be a list of strings", key);
                    return fallback;
                }
                result += element.get_string ();
            }
            return result;
        }
    }
}
