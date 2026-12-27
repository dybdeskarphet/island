// Base of the building blocks users combine into their own modules.
namespace Island {
    public abstract class CustomModule : Module {
        protected Settings settings;

        private Command? command = null;
        private ulong handler = 0;
        private bool watching = false;
        private string[] output_classes = {};

        public static Module? create_custom (string key, Settings settings, Services services) {
            var type = settings.text ("type");
            CustomModule block;
            switch (type) {
                case "row":
                case "column":
                    return new GroupModule (key, settings, services);
                case "label":
                    block = new LabelModule (settings);
                    break;
                case "button":
                    block = new ButtonModule (settings);
                    break;
                case "toggle":
                    block = new ToggleModule (settings);
                    break;
                case "slider":
                    block = new SliderModule (settings);
                    break;
                default:
                    warning ("config: \"%s\" has an unknown type \"%s\"", key, type);
                    return null;
            }
            block.add_css_class (type);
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

        // The "format" setting, falling back to "label", with {} replaced by the output.
        protected string text_for (Output? output) {
            var label = settings.text ("label");
            if (output == null) {
                return label;
            }
            return settings.text ("format", "{}").replace ("{}", output.text);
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
    }
}
