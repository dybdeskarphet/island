// Fixed text, or the output of a command.
namespace Island {
    public class LabelModule : CustomModule {
        private Gtk.Label label;

        public LabelModule (Settings settings) {
            this.settings = settings;
            label = new Gtk.Label (text_for (null));
            label.hexpand = true;
            append (label);
        }

        protected override void show_output (Output output) {
            label.label = text_for (output);
            // Like waybar, a command that prints nothing hides its module.
            visible = output.text != "";
        }
    }
}
