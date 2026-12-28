// What a card shows, worked out from a module's settings and what its source last reported.
namespace Island {
    public class View : Object {
        // The order of a card's parts unless "parts" says otherwise.
        public const string[] PARTS = { "icon", "bar", "text", "buttons" };

        public string icon = "";
        public string image = "";
        public string title = "";
        public string subtitle = "";
        // A short remark at the end of the first line, such as a time.
        public string note = "";
        // True when the subtitle is markup, not plain text.
        public bool markup = false;
        // How full the bar is, from 0 to 1. Below that there is none.
        public double value = -1;
        public bool hidden = false;
        public string[] classes = {};
        // Of a list row: the placeholder of a text field under it, none if empty.
        public string input = "";
        // Whether what is typed there stays hidden.
        public bool secret = false;
        public Settings[] buttons = {};
        // "on-click" or "on-right-click" keeps the buttons away until then.
        public string buttons_shown = "";

        // "overrides" is a module's "popup" or "alert" settings, which win over everything.
        public static View of (Settings module, Settings? overrides, Output? output) {
            var view = new View ();
            view.icon = pick (module, overrides, output, "icon");
            view.image = pick (module, overrides, output, "image");
            view.title = pick (module, overrides, output, "title");
            view.subtitle = pick (module, overrides, output, "subtitle");
            view.note = pick (module, overrides, output, "note");
            view.value = fraction (module, overrides, output);
            view.classes = classes_of (module, overrides, output);
            if (output != null) {
                view.hidden = !output.visible || is_hidden (module, output)
                    || (overrides != null && is_hidden (overrides, output));
                // A module that only has a command shows what the command prints.
                if (view.title == "" && !describes_itself (module)) {
                    view.title = output.text;
                }
            }
            return view;
        }

        // A list row. What a source reports is data, so nothing in it is treated as a template.
        // The list's "row" settings are, and win: its "kinds" by the row's "kind", and its
        // "states" by the row's "state".
        public static View of_row (Settings item, Settings? row) {
            var view = new View ();
            view.icon = item.text ("icon");
            view.image = item.text ("image");
            view.title = item.text ("title");
            view.subtitle = item.text ("subtitle");
            view.note = item.text ("note");
            view.markup = item.boolean ("markup", false);
            view.buttons = item.objects ("buttons");
            view.buttons_shown = item.boolean ("fold-buttons", false) ? "on-click" : "";
            if (item.has ("value")) {
                // A reading may well run past the bar, as a temperature does.
                view.value = item.number ("value", 0, -double.MAX, double.MAX).clamp (0, 100) / 100;
            }
            string[] classes = item.classes ();
            if (item.boolean ("active", false)) {
                classes += "active";
            }
            view.classes = classes;
            if (row == null) {
                return view;
            }

            var fields = Output.parse (item.to_text ());
            view.lay_over (row, fields);
            var kinds = row.child ("kinds");
            if (kinds != null) {
                view.lay_over (kinds.child_if_object (item.text ("kind"))
                    ?? kinds.child_if_object ("default"), fields);
            }
            var states = row.child ("states");
            if (states != null) {
                view.lay_over (states.child_if_object (item.text ("state")), fields);
            }
            return view;
        }

        private void lay_over (Settings? layer, Output fields) {
            if (layer == null) {
                return;
            }
            icon = layer.has ("icon") ? fill (layer.text ("icon"), fields) : icon;
            image = layer.has ("image") ? fill (layer.text ("image"), fields) : image;
            title = layer.has ("title") ? fill (layer.text ("title"), fields) : title;
            note = layer.has ("note") ? fill (layer.text ("note"), fields) : note;
            if (layer.has ("subtitle")) {
                subtitle = fill (layer.text ("subtitle"), fields);
                markup = false;
            }
            input = layer.text ("input", input);
            secret = layer.boolean ("secret", secret);
            if (layer.has ("buttons")) {
                buttons = layer.objects ("buttons");
            }
            buttons_shown = layer.text ("buttons-shown", buttons_shown);
            string[] both = classes;
            foreach (unowned string css_class in layer.classes ()) {
                both += css_class;
            }
            classes = both;
        }

        // Replaces {} with the output's text and {name} with what it printed under that name.
        // "words" says what to show instead of a code, by the field's name and then the code.
        public static string fill (string template, Output? output, Settings? words = null) {
            if (!("{" in template)) {
                return template;
            }
            var result = new StringBuilder ();
            int start = 0;
            int open;
            while ((open = template.index_of_char ('{', start)) >= 0) {
                int close = template.index_of_char ('}', open);
                if (close < 0) {
                    break;
                }
                result.append (template[start : open]);
                var name = template[open + 1 : close];
                if (output != null) {
                    result.append (value_of (name, output, words));
                }
                start = close + 1;
            }
            result.append (template.substring (start));
            return result.str;
        }

        private static string value_of (string name, Output output, Settings? words) {
            if (name == "") {
                return output.text;
            }
            if (name == "value" && output.has_value) {
                return "%g".printf (Math.round (output.value));
            }
            var found = output.field (name) ?? "";
            var table = words != null ? words.child_if_object (name) : null;
            return table != null ? table.text (found, found) : found;
        }

        private static string pick (Settings module, Settings? overrides, Output? output,
            string key) {
            var words = (overrides != null ? overrides.child_if_object ("words") : null)
                ?? module.child_if_object ("words");
            if (overrides != null) {
                var state = output != null ? output.state_of (overrides) : null;
                if (state != null && state.has (key)) {
                    return fill (state.text (key), output, words);
                }
                if (overrides.has (key)) {
                    return fill (overrides.text (key), output, words);
                }
            }
            var printed = output != null ? output.field (key) : null;
            if (printed != null) {
                return printed;
            }
            var own = output != null ? output.state_of (module) : null;
            if (own != null && own.has (key)) {
                return fill (own.text (key), output, words);
            }
            if (key == "icon" && output != null && module.has ("icons")) {
                return icon_for_value (module, output);
            }
            return fill (module.text (key), output, words);
        }

        // "icons" runs from empty to full, like waybar's format-icons.
        private static string icon_for_value (Settings module, Output output) {
            var icons = module.strings ("icons", {});
            if (icons.length == 0) {
                return module.text ("icon");
            }
            int index = (int) (position (module, output.value) * icons.length);
            return icons[index.clamp (0, icons.length - 1)];
        }

        private static double position (Settings module, double value) {
            double min = module.number ("min", 0, -1000000, 1000000);
            double max = double.max (min + 1, module.number ("max", 100, -1000000, 1000000));
            return ((value - min) / (max - min)).clamp (0, 1);
        }

        // Only settings ask for a bar: many sources report a number that isn't one to show.
        private static double fraction (Settings module, Settings? overrides, Output? output) {
            var source = overrides != null && overrides.has ("value") ? overrides : module;
            var template = source.text ("value");
            if (template == "" && module.text ("type") == "slider") {
                template = "{value}";
            }
            double number = 0;
            var text = fill (template, output);
            // try_parse accepts an empty string as zero.
            if (output == null || text == "" || !double.try_parse (text, out number)) {
                return -1;
            }
            return position (module, number);
        }

        private static string[] classes_of (Settings module, Settings? overrides,
            Output? output) {
            string[] classes = {};
            if (output == null) {
                return classes;
            }
            var own = output.state_of (module);
            // Plain text such as "92°C" is no state unless the module says it is one.
            if ((own != null || output.field ("state") != null) && output.state_name () != "") {
                classes += output.state_name ();
            }
            if (own != null) {
                foreach (unowned string css_class in own.classes ()) {
                    classes += css_class;
                }
            }
            var other = overrides != null ? output.state_of (overrides) : null;
            if (other != null) {
                foreach (unowned string css_class in other.classes ()) {
                    classes += css_class;
                }
            }
            foreach (unowned string css_class in output.classes) {
                classes += css_class;
            }
            if (output.active) {
                classes += "active";
            }
            return classes;
        }

        private static bool is_hidden (Settings settings, Output output) {
            var state = output.state_of (settings);
            return state != null && state.boolean ("hidden", false);
        }

        private static bool describes_itself (Settings module) {
            return module.has ("title") || module.has ("icon") || module.has ("icons")
                || module.has ("states") || module.text ("type") == "slider";
        }
    }
}
