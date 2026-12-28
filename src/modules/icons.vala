// A source's rows as a line of small buttons, such as the tray.
namespace Island {
    public class IconsModule : CustomModule {
        private Gtk.Box strip = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        // By everything a row says, so that unchanged ones are kept.
        private HashTable<string, Gtk.Button> built =
            new HashTable<string, Gtk.Button> (str_hash, str_equal);

        public IconsModule (Settings settings) {
            this.settings = settings;
            strip.add_css_class ("strip");
            strip.hexpand = true;
            strip.halign = Gtk.Align.CENTER;
            append (strip);
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_view (View view, Output output) {
            var previous = (owned) built;
            built = new HashTable<string, Gtk.Button> (str_hash, str_equal);
            while (strip.get_first_child () != null) {
                strip.remove (strip.get_first_child ());
            }
            foreach (unowned Settings item in output.items) {
                var key = item.to_text ();
                var button = previous.lookup (key);
                if (button == null || built.contains (key)) {
                    button = button_of (item);
                }
                built.insert (key, button);
                strip.append (button);
            }
        }

        private Gtk.Button button_of (Settings item) {
            var card = new Card (settings.strings ("parts", { "icon" }), false);
            card.update (View.of_row (item, settings.child ("row")));
            var button = new Gtk.Button ();
            button.add_css_class ("strip-item");
            button.child = card;
            button.tooltip_text = item.text ("title");
            button.set_data<Settings> ("row", item);

            var click = new Gtk.GestureClick ();
            click.button = 0;
            // Before the button's own handling, which only knows the left button.
            click.propagation_phase = Gtk.PropagationPhase.CAPTURE;
            click.pressed.connect (claim);
            click.released.connect (on_click);
            button.add_controller (click);

            var scroll = new Gtk.EventControllerScroll (
                Gtk.EventControllerScrollFlags.VERTICAL | Gtk.EventControllerScrollFlags.DISCRETE);
            scroll.scroll.connect (on_row_scroll);
            button.add_controller (scroll);
            return button;
        }

        private void claim (Gtk.GestureClick click, int presses, double x, double y) {
            click.set_state (Gtk.EventSequenceState.CLAIMED);
        }

        // Left runs the row, or opens its menu if that is all it has; right opens the menu.
        private void on_click (Gtk.GestureClick click, int presses, double x, double y) {
            var item = click.widget.get_data<Settings> ("row");
            var id = item.text ("id");
            var button = click.get_current_button ();
            var menu = button == Gdk.BUTTON_SECONDARY
                || (button == Gdk.BUTTON_PRIMARY && item.boolean ("menu-only", false));
            var line = settings.text (menu ? "on-right-click" : "on-click");
            if (line != "") {
                Command.act.begin (line, id);
            } else if (source == null) {
                return;
            } else if (button == Gdk.BUTTON_MIDDLE) {
                source.run ("middle", id);
            } else if (!menu) {
                source.run ("pick", id);
            } else if (item.boolean ("menu", false)) {
                source.run ("menu", id);
                open_requested (settings.strings ("menu", {}));
            } else {
                source.run ("context", id);
            }
        }

        private bool on_row_scroll (Gtk.EventControllerScroll scroll, double dx, double dy) {
            var item = scroll.widget.get_data<Settings> ("row");
            if (source != null) {
                source.run (dy < 0 ? "scroll-up" : "scroll-down", item.text ("id"));
            }
            return true;
        }
    }
}
