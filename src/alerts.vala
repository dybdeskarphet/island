// Which conditions currently want attention, and how each should be shown.
namespace Island {
    public class Alert : Object {
        public string name;
        public View view;
        // Which parts of the card, in order.
        public string[] parts = View.PARTS;
        public Settings[] buttons = {};
        public int wrap = 1;
        // Buttons under the text, rather than beside it.
        public bool buttons_below = false;
        // Buttons stay hidden until a click, and without any a click dismisses.
        public bool buttons_folded = false;
        // Zero stays until it is dealt with.
        public int duration_ms;
        public bool show_when_hidden;
        // What a click on it acts on, if anything.
        public Provider? provider = null;
        public string id = "";
        // True for a condition, which goes on until it ends rather than being announced once.
        public bool lasting = false;

        // Reads how a popup or alert should look from its settings.
        public void read (Settings? options, int default_ms, bool default_show_when_hidden) {
            duration_ms = default_ms;
            show_when_hidden = default_show_when_hidden;
            if (options == null) {
                return;
            }
            parts = options.strings ("parts", parts);
            buttons = options.objects ("buttons");
            buttons_below = options.text ("buttons-position") == "below";
            buttons_folded = options.text ("buttons-shown") == "on-click";
            wrap = (int) options.number ("wrap", wrap, 1, 10);
            duration_ms = (int) options.number ("duration-ms", duration_ms, 0, 600000);
            show_when_hidden = options.boolean ("show-when-hidden", show_when_hidden);
        }
    }

    public class Alerts : Object {
        // A condition started, or changed its class, for example from warning to critical.
        public signal void raised (Alert alert);
        // The set of current conditions, or one of their texts, changed.
        public signal void changed ();
        // What was announced under this name and id no longer exists.
        public signal void retracted (string name, string id);
        // A condition is over.
        public signal void ended (string name);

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

        public void retract (string name, string id) {
            retracted (name, id);
        }

        public void update (string name, Settings module, Settings? options, Output output) {
            if (!output.alert) {
                if (current.remove (name)) {
                    changed ();
                    ended (name);
                }
                return;
            }

            var alert = new Alert ();
            alert.name = name;
            alert.lasting = true;
            alert.view = View.of (module, options, output);
            if (alert.view.title == "" && alert.view.subtitle == "") {
                alert.view.title = output.text;
            }
            // "class" on the alert itself marks its card, as with "loud".
            if (options != null) {
                string[] classes = alert.view.classes;
                foreach (unowned string css_class in options.classes ()) {
                    classes += css_class;
                }
                alert.view.classes = classes;
            }
            if (alert.view.icon == "") {
                alert.view.icon = "●";
            }
            // Unless the config says otherwise, only critical alerts bring a hidden island out.
            alert.read (options, 4000, "critical" in alert.view.classes);

            var previous = current.lookup (name);
            bool is_new = previous == null
                || string.joinv (" ", previous.view.classes)
                    != string.joinv (" ", alert.view.classes);
            current.insert (name, alert);
            changed ();
            if (is_new) {
                raised (alert);
            }
        }
    }
}
