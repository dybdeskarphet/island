// One row of a list: a card, perhaps a button to dismiss it and a field to type into.
namespace Island {
    public class ListRow : Gtk.Box {
        // A click that means the row itself.
        public signal void picked ();
        public signal void dismissed ();
        public signal void button_picked (Settings button);
        public signal void entered (string text);
        // Typing was given up with Escape.
        public signal void cancelled ();
        // Its buttons were unfolded or folded away.
        public signal void folded (bool away);

        public string id { get; private set; }
        // Picking it is the last thing to do, so the island closes.
        public bool closes { get; private set; }

        private Card card;
        private string buttons_shown;

        public ListRow (Settings item, Settings list, bool unfolded) {
            add_css_class ("entry");
            var row = list.child ("row");
            var view = View.of_row (item, row);
            id = item.text ("id", view.title);
            closes = item.boolean ("closes", false);
            buttons_shown = view.buttons_shown;

            var parts = list.strings ("parts", View.PARTS);
            card = new Card (row != null ? row.strings ("parts", parts) : parts,
                list.text ("buttons-position") == "below");
            card.set_wrap ((int) list.number ("wrap", 1, 1, 10));
            card.set_fill ();
            card.buttons.set_entries (view.buttons);
            card.buttons.picked.connect (on_button);
            card.update (view);
            if (buttons_shown != "") {
                card.fold (!unfolded);
            }
            foreach (unowned string css_class in view.classes) {
                add_css_class (css_class);
            }

            var line = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            // So that a short row still has its content in the middle.
            line.vexpand = true;
            line.append (card);
            if (item.boolean ("dismissible", false)) {
                var dismiss = new Gtk.Button.with_label (list.text ("dismiss-label", "×"));
                dismiss.add_css_class ("dismiss");
                dismiss.valign = Gtk.Align.START;
                dismiss.clicked.connect (on_dismiss);
                line.append (dismiss);
            }
            orientation = Gtk.Orientation.VERTICAL;
            append (line);
            if (view.input != "") {
                append (field (view.input, view.secret));
            }

            var click = new Gtk.GestureClick ();
            click.button = 0;
            click.released.connect (on_click);
            add_controller (click);
        }

        private Gtk.Widget field (string placeholder, bool secret) {
            Gtk.Widget widget;
            if (secret) {
                var password = new Gtk.PasswordEntry ();
                password.show_peek_icon = true;
                password.placeholder_text = placeholder;
                password.activate.connect (on_password);
                widget = password;
            } else {
                var entry = new Gtk.Entry ();
                entry.placeholder_text = placeholder;
                entry.activate.connect (on_entry);
                widget = entry;
            }
            widget.add_css_class ("field");
            var keys = new Gtk.EventControllerKey ();
            // Before the island, which takes Escape to mean the whole page.
            keys.propagation_phase = Gtk.PropagationPhase.CAPTURE;
            keys.key_pressed.connect (on_field_key);
            widget.add_controller (keys);
            // Ready to type as soon as it appears.
            widget.map.connect (focus_field);
            return widget;
        }

        private bool on_field_key (Gtk.EventControllerKey keys, uint key, uint code,
            Gdk.ModifierType held) {
            if (key != Gdk.Key.Escape) {
                return false;
            }
            cancelled ();
            return true;
        }

        private void focus_field (Gtk.Widget widget) {
            widget.grab_focus ();
        }

        private void on_password (Gtk.PasswordEntry password) {
            entered (password.text);
            password.text = "";
        }

        private void on_entry (Gtk.Entry entry) {
            entered (entry.text);
            entry.text = "";
        }

        private void on_click (Gtk.GestureClick click, int presses, double x, double y) {
            if (Buttons.covers (this, x, y)) {
                return;
            }
            bool right = click.get_current_button () == Gdk.BUTTON_SECONDARY;
            if (buttons_shown == (right ? "on-right-click" : "on-click")) {
                toggle_buttons ();
            } else if (right) {
                dismissed ();
            } else {
                picked ();
            }
        }

        private void toggle_buttons () {
            if (card.buttons.is_empty) {
                dismissed ();
                return;
            }
            card.fold (!card.is_folded);
            folded (card.is_folded);
        }

        private void on_button (Buttons buttons, Settings button) {
            button_picked (button);
        }

        private void on_dismiss () {
            dismissed ();
        }
    }
}
