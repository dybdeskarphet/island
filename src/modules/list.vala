// Rows made from what a source reports, such as networks or audio outputs.
namespace Island {
    public class ListModule : CustomModule {
        private const int MAX_HEIGHT = 360;

        private Gtk.Box entries = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Gtk.Label empty = new Gtk.Label ("");

        public ListModule (Settings settings) {
            this.settings = settings;
            var content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            content.hexpand = true;

            // Buttons that act on the whole list, such as clearing it.
            var header = new Buttons ();
            header.set_entries (settings.objects ("buttons"));
            header.picked.connect (on_header_button);
            content.append (header);

            empty.add_css_class ("placeholder");
            empty.label = settings.text ("empty");
            empty.visible = false;
            content.append (empty);

            // Long lists scroll instead of pushing the island off the screen.
            var scroller = new Gtk.ScrolledWindow ();
            scroller.hscrollbar_policy = Gtk.PolicyType.NEVER;
            scroller.propagate_natural_height = true;
            scroller.max_content_height =
                (int) settings.number ("max-height", MAX_HEIGHT, 40, 4000);
            entries.add_css_class ("entries");
            scroller.child = entries;
            content.append (scroller);
            append (content);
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
            empty.visible = output.items.length == 0 && empty.label != "";
            tell_shown ();
        }

        protected override void shown_changed () {
            base.shown_changed ();
            tell_shown ();
        }

        // Lets a source know its rows are on screen, so it can count them as read.
        private void tell_shown () {
            if (shown && source != null) {
                source.run ("shown");
            }
        }

        private void on_header_button (Settings button) {
            if (button.has ("on-click")) {
                run_action (button.text ("on-click"));
            } else if (source != null) {
                source.run (button.text ("action"));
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
            click.button = 0;
            click.released.connect (on_row_clicked);
            row.add_controller (click);
            return row;
        }

        // The id is passed in the environment, never pasted into the command, because names such
        // as a network's come from strangers and could otherwise run as shell code.
        private void on_row_clicked (Gtk.GestureClick click, int presses, double x, double y) {
            var id = click.widget.get_data<string> ("id");
            // A right click removes the row, where the source can.
            if (click.get_current_button () == Gdk.BUTTON_SECONDARY) {
                if (source != null) {
                    source.run ("dismiss", id);
                }
                return;
            }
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
