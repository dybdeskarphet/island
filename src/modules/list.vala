// Rows made from what a source reports, such as networks or audio outputs.
namespace Island {
    public class ListModule : CustomModule {
        private const int MAX_HEIGHT = 360;

        private Gtk.ScrolledWindow scroller = new Gtk.ScrolledWindow ();
        private Gtk.Box entries = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private HashTable<string, Gtk.Widget> built =
            new HashTable<string, Gtk.Widget> (str_hash, str_equal);
        private Gtk.Label empty = new Gtk.Label ("");
        private Gtk.Box content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Gtk.Box header = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        // Rows the user has unfolded, which a rebuild of the list keeps open.
        private GenericSet<string> unfolded = new GenericSet<string> (str_hash, str_equal);

        public ListModule (Settings settings) {
            this.settings = settings;
            content.add_css_class ("list-content");
            content.hexpand = true;

            // A heading and buttons that act on the whole list, such as clearing it.
            var heading = new Gtk.Label (settings.text ("title"));
            heading.add_css_class ("list-title");
            heading.ellipsize = Pango.EllipsizeMode.END;
            heading.xalign = 0;
            heading.hexpand = true;
            var buttons = new Buttons ();
            buttons.set_entries (settings.objects ("buttons"));
            buttons.picked.connect (on_header_button);
            header.add_css_class ("list-header");
            header.append (heading);
            header.append (buttons);
            header.visible = heading.label != "" || buttons.visible;
            content.append (header);

            empty.add_css_class ("placeholder");
            empty.label = settings.text ("empty");
            empty.vexpand = true;
            empty.valign = Gtk.Align.CENTER;
            empty.visible = false;
            content.append (empty);

            // Long lists scroll instead of pushing the island off the screen. They still use all
            // the room a page has, and their scrollbar sits beside the rows, not over them.
            scroller.vexpand = true;
            scroller.overlay_scrolling = false;
            scroller.hscrollbar_policy = Gtk.PolicyType.NEVER;
            scroller.propagate_natural_height = true;
            scroller.max_content_height =
                (int) settings.number ("max-height", MAX_HEIGHT, 40, 4000);
            entries.add_css_class ("entries");
            entries.valign = Gtk.Align.START;
            scroller.child = entries;
            content.append (scroller);
            append (content);
        }

        public override Gtk.Widget? take_header () {
            if (header.parent != content) {
                return null;
            }
            content.remove (header);
            return header;
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_view (View view, Output output) {
            // Rows that haven't changed are kept, so a long list costs little to update.
            var previous = (owned) built;
            built = new HashTable<string, Gtk.Widget> (str_hash, str_equal);
            while (entries.get_first_child () != null) {
                entries.remove (entries.get_first_child ());
            }
            foreach (unowned Settings item in output.items) {
                var key = item.to_text ();
                Gtk.Widget entry = previous.lookup (key);
                if (entry == null || entry.parent != null) {
                    entry = row (item);
                }
                built.insert (key, entry);
                entries.append (entry);
            }
            empty.visible = output.items.length == 0 && empty.label != "";
            scroller.visible = output.items.length > 0;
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
            var card = new Card (settings.strings ("parts", View.PARTS),
                settings.text ("buttons-position") == "below");
            card.set_wrap ((int) settings.number ("wrap", 1, 1, 10));
            card.set_fill ();
            card.buttons.set_entries (item.objects ("buttons"));
            card.buttons.picked.connect (on_button);
            var view = View.of_data (item, settings);
            card.update (view);

            var row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            row.add_css_class ("entry");
            foreach (unowned string css_class in view.classes) {
                row.add_css_class (css_class);
            }
            row.append (card);
            if (item.boolean ("dismissible", false)) {
                var dismiss = new Gtk.Button.with_label ("×");
                dismiss.add_css_class ("dismiss");
                dismiss.valign = Gtk.Align.START;
                dismiss.set_data<string> ("id", item.text ("id"));
                dismiss.clicked.connect (on_dismiss);
                row.append (dismiss);
            }
            var id = item.text ("id", item.text ("title"));
            row.set_data<string> ("id", id);
            card.buttons.set_data<string> ("id", id);
            if (item.boolean ("fold-buttons", false)) {
                row.set_data<Card> ("card", card);
                card.fold (!unfolded.contains (id));
            }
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
            var card = click.widget.get_data<Card> ("card");
            var line = settings.text ("on-click");
            if (card != null) {
                toggle_buttons (card, id);
            } else if (line != "") {
                Command.act.begin (line, id, (object, result) => refresh ());
            } else if (source != null) {
                source.run ("pick", id);
            }
        }

        private void toggle_buttons (Card card, string id) {
            if (card.buttons.is_empty) {
                if (source != null) {
                    source.run ("dismiss", id);
                }
                return;
            }
            card.fold (!card.is_folded);
            if (card.is_folded) {
                unfolded.remove (id);
            } else {
                unfolded.add (id);
            }
            content_changed ();
        }

        private void on_dismiss (Gtk.Button button) {
            if (source != null) {
                source.run ("dismiss", button.get_data<string> ("id"));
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
