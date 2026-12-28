// One line printed by a user's command: plain text, or JSON like waybar's custom modules.
namespace Island {
    public class Output : Object {
        public string text = "";
        public string[] classes = {};
        public bool alert = false;
        public double value = 0;
        // False if nothing printed could be read as a number, so 0 isn't mistaken for one.
        public bool has_value = false;
        public bool active = false;
        // False takes the module off the island until it prints something else.
        public bool visible = true;
        // Rows for a list module.
        public Settings[] items = {};
        // The whole object, if the line was JSON.
        private Settings? json = null;

        // Which entry of a module's "states" applies: "state", or else the text.
        public string state_name () {
            var name = field ("state");
            return name ?? text;
        }

        // A copy with another verdict. A state given here takes the place of the printed one.
        public Output restated (bool alert, string[] classes, string? state) {
            var result = new Output ();
            result.text = text;
            result.value = value;
            result.has_value = has_value;
            result.active = active;
            result.visible = visible;
            result.items = items;
            result.alert = alert;
            result.classes = classes;
            result.json = json;
            if (state != null && json != null) {
                var other = new Json.Object ();
                other.set_string_member ("state", state);
                result.json = json.overridden_by (new Settings (other));
            }
            return result;
        }

        // A copy with other rows.
        public Output with_items (Settings[] rows) {
            var result = restated (alert, classes, null);
            result.items = rows;
            return result;
        }

        // What a module's "states" say about this output, if anything.
        public Settings? state_of (Settings settings) {
            var states = settings.child ("states");
            return states != null ? states.child_if_object (state_name ()) : null;
        }

        // Something the command printed itself, or null.
        public string? field (string key) {
            return json != null && json.has (key) ? json.printable (key) : null;
        }

        public static Output parse (string line) {
            var output = new Output ();
            var parser = new Json.Parser ();
            var trimmed = line.strip ();

            if (trimmed.has_prefix ("{")) {
                try {
                    parser.load_from_data (trimmed);
                    var root = parser.get_root ();
                    if (root.get_node_type () == Json.NodeType.OBJECT) {
                        output.read (new Settings (root.get_object ()));
                        return output;
                    }
                } catch (Error error) {
                    // Not JSON after all, so it is shown as text.
                    debug ("%s", error.message);
                }
            }
            output.read_plain (trimmed);
            return output;
        }

        private void read_plain (string line) {
            text = line;
            // try_parse accepts an empty string as zero.
            // And "nan" as a number, which no bar can be drawn from.
            has_value = line != "" && double.try_parse (line, out value) && value.is_finite ();
            if (!has_value) {
                value = 0;
            }
            active = line == "on" || line == "true" || line == "yes" || line == "1";
        }

        private void read (Settings object) {
            json = object;
            read_plain (object.text ("text"));
            classes = object.classes ();
            alert = object.boolean ("alert", false);
            // In JSON only "active" lights a tile up, or a count of 1 would do it too.
            active = false;
            value = object.number ("percentage", value, -double.MAX, double.MAX);
            value = object.number ("value", value, -double.MAX, double.MAX);
            has_value = has_value || object.has ("value") || object.has ("percentage");
            active = object.boolean ("active", active);
            visible = object.boolean ("visible", true);
            items = object.objects ("items");
        }
    }
}
