// Rows made from what a source reports, such as networks or audio outputs.
namespace Island {
    public class ListModule : CustomModule {
        private Gtk.Box entries = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);

        public ListModule (Settings settings) {
            this.settings = settings;
            entries.add_css_class ("entries");
            entries.hexpand = true;
            append (entries);
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_view (View view, Output output) {
            while (entries.get_first_child () != null) {
                entries.remove (entries.get_first_child ());
            }
            foreach (unowned Settings item in output.items) {
                entries.append (row (item));
            }
        }

        private Gtk.Widget row (Settings item) {
            var card = new Card (settings.strings ("parts", View.PARTS));
            card.set_wrap ((int) settings.number ("wrap", 1, 1, 10));
            card.set_fill ();
            card.buttons.set_entries (item.objects ("buttons"));
            card.buttons.picked.connect (on_button);
            var view = View.of_data (item);
            card.update (view);

            var row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            row.add_css_class ("entry");
            foreach (unowned string css_class in view.classes) {
                row.add_css_class (css_class);
            }
            row.append (card);
            var id = item.text ("id", item.text ("title"));
            row.set_data<string> ("id", id);
            card.buttons.set_data<string> ("id", id);
            var click = new Gtk.GestureClick ();
            click.released.connect (on_row_clicked);
            row.add_controller (click);
            return row;
        }

        // The id is passed in the environment, never pasted into the command, because names such
        // as a network's come from strangers and could otherwise run as shell code.
        private void on_row_clicked (Gtk.GestureClick click, int presses, double x, double y) {
            var id = click.widget.get_data<string> ("id");
            var line = settings.text ("on-click");
            if (line != "") {
                Command.act.begin (line, id, (object, result) => refresh ());
            } else if (source != null) {
                source.run ("pick", id);
            }
        }

        private void on_button (Buttons buttons, Settings button) {
            var id = buttons.get_data<string> ("id");
            if (button.has ("on-click")) {
                Command.act.begin (button.text ("on-click"), id, (object, result) => refresh ());
            } else if (source != null) {
                source.run (button.text ("action"), id);
            }
        }
    }
}
