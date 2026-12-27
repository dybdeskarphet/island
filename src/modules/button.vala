// A button that runs a command. Its text may come from another command.
namespace Island {
    public class ButtonModule : CustomModule {
        private Gtk.Button button;

        public ButtonModule (Settings settings) {
            this.settings = settings;
            button = new Gtk.Button.with_label (text_for (null));
            button.hexpand = true;
            button.clicked.connect (on_clicked);
            append (button);
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_output (Output output) {
            button.label = text_for (output);
        }

        private void on_clicked () {
            run_action (settings.text ("on-click"));
        }
    }
}
