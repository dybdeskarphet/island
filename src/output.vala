// One line printed by a user's command: plain text, or JSON like waybar's custom modules.
namespace Island {
    // One row of a list module.
    public class ListItem : Object {
        public string id = "";
        public string icon = "";
        public string title = "";
        public string subtitle = "";
        public string[] classes = {};
        public bool active = false;
    }

    public class Output : Object {
        public string text = "";
        public string[] classes = {};
        public bool alert = false;
        public double value = 0;
        public bool active = false;
        public ListItem[] items = {};
        // The whole object, if the line was JSON.
        private Settings? json = null;

        // Which entry of a module's "states" applies: "state", or else the text.
        public string state_name () {
            var name = field ("state");
            return name ?? text;
        }

        // Something the command printed itself, or null.
        public string? field (string key) {
            return json != null && json.has (key) ? json.text (key) : null;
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
            double.try_parse (line, out value);
            active = line == "on" || line == "true" || line == "yes" || line == "1";
        }

        private void read (Settings object) {
            json = object;
            read_plain (object.text ("text"));
            classes = object.classes ();
            alert = object.boolean ("alert", false);
            value = object.number ("percentage", value, -double.MAX, double.MAX);
            value = object.number ("value", value, -double.MAX, double.MAX);
            active = object.boolean ("active", active);
            ListItem[] found = {};
            foreach (var node in object.elements ("items")) {
                if (node.get_node_type () != Json.NodeType.OBJECT) {
                    continue;
                }
                var entry = new Settings (node.get_object ());
                var item = new ListItem ();
                item.title = entry.text ("title");
                item.id = entry.text ("id", item.title);
                item.icon = entry.text ("icon");
                item.subtitle = entry.text ("subtitle");
                item.classes = entry.classes ();
                item.active = entry.boolean ("active", false);
                found += item;
            }
            items = found;
        }
    }
}
