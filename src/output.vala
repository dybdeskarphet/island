// One line printed by a user's command: plain text, or JSON like waybar's custom modules.
namespace Island {
    public class Output : Object {
        public string text = "";
        public string[] classes = {};
        public bool alert = false;
        public double value = 0;
        public bool active = false;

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

        private void read (Settings json) {
            read_plain (json.text ("text"));
            classes = json.classes ();
            alert = json.boolean ("alert", false);
            value = json.number ("percentage", value, -double.MAX, double.MAX);
            value = json.number ("value", value, -double.MAX, double.MAX);
            active = json.boolean ("active", active);
        }
    }
}
