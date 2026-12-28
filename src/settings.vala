// Typed reading of one JSON object from the config, with a warning for every bad value.
namespace Island {
    public class Settings : Object {
        private Json.Object object;

        public Settings (Json.Object object) {
            this.object = object;
        }

        public bool has (string key) {
            return object.has_member (key);
        }

        public List<weak string> keys () {
            return object.get_members ();
        }

        public double number (string key, double fallback, double min, double max) {
            if (!has (key)) {
                return fallback;
            }
            var node = object.get_member (key);
            if (is_value (node, typeof (int64)) || is_value (node, typeof (double))) {
                double value = is_value (node, typeof (int64))
                    ? (double) node.get_int ()
                    : node.get_double ();
                if (value >= min && value <= max) {
                    return value;
                }
            }
            warning ("config: \"%s\" must be a number from %g to %g", key, min, max);
            return fallback;
        }

        public bool boolean (string key, bool fallback) {
            if (!has (key)) {
                return fallback;
            }
            var node = object.get_member (key);
            if (is_value (node, typeof (bool))) {
                return node.get_boolean ();
            }
            warning ("config: \"%s\" must be true or false", key);
            return fallback;
        }

        public string text (string key, string fallback = "") {
            if (!has (key)) {
                return fallback;
            }
            var node = object.get_member (key);
            if (is_value (node, typeof (string))) {
                return node.get_string ();
            }
            warning ("config: \"%s\" must be a string", key);
            return fallback;
        }

        public string[] strings (string key, string[] fallback) {
            if (!has (key)) {
                return fallback;
            }
            var node = object.get_member (key);
            string[] result = {};
            if (node.get_node_type () == Json.NodeType.ARRAY) {
                foreach (var element in node.get_array ().get_elements ()) {
                    if (is_value (element, typeof (string))) {
                        result += element.get_string ();
                    }
                }
                if (result.length == node.get_array ().get_length ()) {
                    return result;
                }
            }
            warning ("config: \"%s\" must be a list of strings", key);
            return fallback;
        }

        // A copy of these settings with the other's keys laid over them.
        public Settings overridden_by (Settings other) {
            var merged = new Json.Object ();
            foreach (unowned Settings layer in new Settings[] { this, other }) {
                foreach (unowned string key in layer.keys ()) {
                    merged.set_member (key, layer.object.get_member (key).copy ());
                }
            }
            return new Settings (merged);
        }

        // These settings with the other's laid over them object by object, so that one word deep
        // inside can be changed alone. Lists and plain values are replaced whole.
        public Settings extended_by (Settings other) {
            return new Settings (merge (object, other.object));
        }

        // A string, number or true/false as text, such as a field a command printed.
        public string printable (string key) {
            if (!has (key)) {
                return "";
            }
            var node = object.get_member (key);
            if (is_value (node, typeof (string))) {
                return node.get_string ();
            }
            if (is_value (node, typeof (bool))) {
                return node.get_boolean ().to_string ();
            }
            return node.get_node_type () == Json.NodeType.VALUE ? Json.to_string (node, false) : "";
        }

        // All of it, to tell whether two are the same.
        public string to_text () {
            var node = new Json.Node (Json.NodeType.OBJECT);
            node.set_object (object);
            return Json.to_string (node, false);
        }

        // The objects in a list. Anything else in it is skipped with a warning.
        public Settings[] objects (string key) {
            Settings[] result = {};
            foreach (var node in elements (key)) {
                if (node.get_node_type () == Json.NodeType.OBJECT) {
                    result += new Settings (node.get_object ());
                } else {
                    warning ("config: \"%s\" must be a list of objects", key);
                }
            }
            return result;
        }

        // A list of numbers. Empty if it is anything else.
        public double[] numbers (string key) {
            double[] result = {};
            foreach (var node in elements (key)) {
                if (node.get_node_type () != Json.NodeType.VALUE) {
                    return {};
                }
                var type = node.get_value_type ();
                if (type != typeof (int64) && type != typeof (double)) {
                    return {};
                }
                result += node.get_double ();
            }
            return result;
        }

        // CSS class names, given as one string or a list.
        public string[] classes (string key = "class") {
            var given = has (key) && is_value (object.get_member (key), typeof (string))
                ? text (key).split (" ") : strings (key, {});
            // GTK complains about an empty name, which a doubled space would make.
            string[] names = {};
            foreach (unowned string name in given) {
                if (name != "") {
                    names += name;
                }
            }
            return names;
        }

        public Settings? child (string key) {
            if (!has (key)) {
                return null;
            }
            var node = object.get_member (key);
            if (node.get_node_type () == Json.NodeType.OBJECT) {
                return new Settings (node.get_object ());
            }
            warning ("config: \"%s\" must be an object", key);
            return null;
        }

        // For settings that may be an object or something simpler.
        public Settings? child_if_object (string key) {
            bool is_object = has (key)
                && object.get_member (key).get_node_type () == Json.NodeType.OBJECT;
            return is_object ? child (key) : null;
        }

        // The entries of a list, whatever their type.
        public List<weak Json.Node> elements (string key) {
            if (has (key)) {
                var node = object.get_member (key);
                if (node.get_node_type () == Json.NodeType.ARRAY) {
                    return node.get_array ().get_elements ();
                }
                warning ("config: \"%s\" must be a list", key);
            }
            return new List<weak Json.Node> ();
        }

        private static Json.Object merge (Json.Object under, Json.Object over) {
            var merged = new Json.Object ();
            foreach (unowned string key in under.get_members ()) {
                merged.set_member (key, under.get_member (key).copy ());
            }
            foreach (unowned string key in over.get_members ()) {
                var node = over.get_member (key);
                if (node.get_node_type () == Json.NodeType.OBJECT && merged.has_member (key)
                    && merged.get_member (key).get_node_type () == Json.NodeType.OBJECT) {
                    var deeper = merge (merged.get_object_member (key), node.get_object ());
                    merged.set_object_member (key, deeper);
                } else {
                    merged.set_member (key, node.copy ());
                }
            }
            return merged;
        }

        private static bool is_value (Json.Node node, Type type) {
            return node.get_node_type () == Json.NodeType.VALUE && node.get_value_type () == type;
        }
    }
}
