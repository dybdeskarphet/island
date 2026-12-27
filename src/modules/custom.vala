// Base of the building blocks users combine into their own modules.
namespace Island {
    public abstract class CustomModule : Module {
        protected Settings settings;

        private Command? command = null;
        private ulong handler = 0;
        private bool watching = false;
        private string[] output_classes = {};

        public static Module? create_custom (string key, Settings settings, Services services) {
            var type = settings.text ("type", "tile");
            int columns, rows;
            size_of (settings, type, out columns, out rows);

            CustomModule block;
            switch (type) {
                case "tile":
                    block = new TileModule (settings);
                    break;
                case "slider":
                    block = new SliderModule (settings, rows > columns);
                    block.upright = rows > columns;
                    block.slim = !block.upright;
                    break;
                case "list":
                    block = new ListModule (settings);
                    block.slim = true;
                    break;
                default:
                    warning ("config: \"%s\" has an unknown type \"%s\"", key, type);
                    return null;
            }
            block.columns = columns;
            block.rows = rows;
            var tile = block as TileModule;
            if (tile != null) {
                tile.arrange ();
            }
            // "tile" is the box of the grid, which the panel gives to everything placed there.
            if (type != "tile") {
                block.add_css_class (type);
            }
            if (settings.has ("exec")) {
                block.command = services.command (key, settings);
            }
            return block;
        }

        protected override void attach () {
            if (command == null) {
                return;
            }
            handler = command.updated.connect (on_updated);
            on_updated ();
            shown_changed ();
        }

        protected override void detach () {
            if (command == null) {
                return;
            }
            command.disconnect (handler);
            if (watching) {
                watching = false;
                command.unwatch ();
            }
        }

        protected override void shown_changed () {
            if (command == null || root == null || watching == shown) {
                return;
            }
            watching = shown;
            if (watching) {
                command.watch ();
            } else {
                command.unwatch ();
            }
        }

        protected override void refresh () {
            if (command != null) {
                command.refresh ();
            }
        }

        // What the current state says about this module, if it has states.
        protected Settings? state_of (Output? output) {
            var states = settings.child ("states");
            if (states == null || output == null) {
                return null;
            }
            return states.child_if_object (output.state_name ());
        }

        // A setting as it should read now: the command's own value, else the state's, else the
        // module's, with {} replaced by the command's text.
        protected string shown_setting (string key, Output? output) {
            if (output == null) {
                return settings.text (key).replace ("{}", "");
            }
            var printed = output.field (key);
            if (printed != null) {
                return printed;
            }
            var state = state_of (output);
            var source = state != null && state.has (key) ? state : settings;
            return source.text (key).replace ("{}", output.text);
        }

        // A state may also change what a click or scroll runs.
        protected override string action (string key) {
            var state = state_of (command != null ? command.output : null);
            if (state != null && state.has (key)) {
                return state.text (key);
            }
            return settings.text (key);
        }

        protected override bool has_action (string key) {
            if (settings.has (key)) {
                return true;
            }
            var states = settings.child ("states");
            if (states == null) {
                return false;
            }
            foreach (unowned string name in states.keys ()) {
                var state = states.child_if_object (name);
                if (state != null && state.has (key)) {
                    return true;
                }
            }
            return false;
        }

        protected abstract void show_output (Output output);

        private void on_updated () {
            var output = command.output;
            if (output == null) {
                return;
            }
            foreach (unowned string css_class in output_classes) {
                remove_css_class (css_class);
            }
            output_classes = output.classes;
            foreach (unowned string css_class in output_classes) {
                add_css_class (css_class);
            }
            show_output (output);
            content_changed ();
        }

        private static void size_of (Settings settings, string type, out int columns,
            out int rows) {
            // Sliders and lists take a whole row unless told otherwise.
            columns = type == "tile" ? 1 : FULL_WIDTH;
            rows = 1;
            read_size (settings, ref columns, ref rows);
        }
    }
}
