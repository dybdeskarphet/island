// Which conditions currently want attention, and how each should be shown.
namespace Island {
    public class Alert : Object {
        public string name;
        public string text;
        public string icon;
        public string[] classes;
        public int duration_ms;
        public bool show_when_hidden;
        // Between 0 and 1 draws a bar. Below that there is none.
        public double value = -1;
        // A picture to show instead of the icon.
        public string image = "";
    }

    public class Alerts : Object {
        // A condition started, or changed its class, for example from warning to critical.
        public signal void raised (Alert alert);
        // The set of current conditions, or one of their texts, changed.
        public signal void changed ();

        private HashTable<string, Alert> current =
            new HashTable<string, Alert> (str_hash, str_equal);

        public List<unowned Alert> active () {
            var result = current.get_values ();
            result.sort ((a, b) => strcmp (a.name, b.name));
            return (owned) result;
        }

        // Something worth showing once, which is not a lasting condition.
        public void announce (Alert alert) {
            raised (alert);
        }

        public void update (string name, Settings? options, Output output) {
            if (!output.alert) {
                if (current.remove (name)) {
                    changed ();
                }
                return;
            }

            var alert = new Alert ();
            alert.name = name;
            alert.text = output.text;
            alert.classes = output.classes;
            alert.icon = options != null ? options.text ("icon", "●") : "●";
            alert.duration_ms = options != null
                ? (int) options.number ("duration-ms", 4000, 500, 60000)
                : 4000;
            // Unless the config says otherwise, only critical alerts bring a hidden island out.
            bool serious = "critical" in output.classes;
            alert.show_when_hidden = options != null
                ? options.boolean ("show-when-hidden", serious)
                : serious;

            var previous = current.lookup (name);
            bool is_new = previous == null
                || string.joinv (" ", previous.classes) != string.joinv (" ", alert.classes);
            current.insert (name, alert);
            changed ();
            if (is_new) {
                raised (alert);
            }
        }
    }
}
