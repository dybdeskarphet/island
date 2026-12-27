// An on/off button whose state comes from a command.
namespace Island {
    public class ToggleModule : CustomModule {
        private Gtk.ToggleButton button;

        public ToggleModule (Settings settings) {
            this.settings = settings;
            button = new Gtk.ToggleButton.with_label (text_for (null));
            button.hexpand = true;
            // "clicked" only fires for the user, not when show_output changes the state.
            button.clicked.connect (on_clicked);
            append (button);
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_output (Output output) {
            button.active = output.active;
            // A state such as "on" isn't a caption, so the label wins unless a format is given.
            if (settings.has ("format") || !settings.has ("label")) {
                button.label = text_for (output);
            }
        }

        private void on_clicked () {
            var state = button.active ? "on" : "off";
            run_action (settings.text ("on-change").replace ("{}", state));
            run_action (settings.text ("on-click"));
        }
    }
}
