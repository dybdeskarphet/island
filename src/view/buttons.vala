// A card's small buttons, from the config or from what a source reports.
namespace Island {
    public class Buttons : Gtk.Box {
        public signal void picked (Settings button);

        private Settings[] entries = {};
        private Gtk.Button[] widgets = {};
        private Output? output = null;

        public bool is_empty {
            get { return entries.length == 0; }
        }

        public Buttons () {
            add_css_class ("buttons");
            valign = Gtk.Align.CENTER;
            halign = Gtk.Align.END;
            visible = false;
        }

        // A click handler around buttons must leave their presses alone, or it takes them away.
        public static bool covers (Gtk.Widget area, double x, double y) {
            var widget = area.pick (x, y, Gtk.PickFlags.DEFAULT);
            while (widget != null && widget != area) {
                if (widget is Gtk.Button) {
                    return true;
                }
                widget = widget.parent;
            }
            return false;
        }

        public void set_entries (Settings[] next) {
            while (get_first_child () != null) {
                remove (get_first_child ());
            }
            entries = next;
            widgets = {};
            foreach (unowned Settings entry in entries) {
                var button = new Gtk.Button ();
                var content = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                // Buttons are often wider than what is on them.
                content.halign = Gtk.Align.CENTER;
                content.append (new Icon ());
                content.append (new Gtk.Label (""));
                button.child = content;
                button.set_data<int> ("index", widgets.length);
                button.clicked.connect (on_clicked);
                append (button);
                widgets += button;
            }
            visible = entries.length > 0;
            show_output (output);
        }

        // Icons can follow the state, like play and pause.
        public void show_output (Output? next) {
            output = next;
            for (int i = 0; i < entries.length; i++) {
                var content = widgets[i].child;
                var icon = (Icon) content.get_first_child ();
                var label = (Gtk.Label) content.get_last_child ();
                var state = output != null ? output.state_of (entries[i]) : null;
                icon.show_icon (state != null && state.has ("icon")
                    ? state.text ("icon") : entries[i].text ("icon"));
                label.label = entries[i].text ("title");
                label.visible = label.label != "";
            }
        }

        private void on_clicked (Gtk.Button button) {
            picked (entries[button.get_data<int> ("index")]);
        }
    }
}
