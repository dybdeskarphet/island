// The small buttons a tile can carry, such as a player's.
namespace Island {
    public class TileButtons : Gtk.Box {
        public signal void picked (Settings button);

        private Settings[] entries = {};
        private Gtk.Button[] widgets = {};

        public TileButtons (Settings tile) {
            add_css_class ("buttons");
            valign = Gtk.Align.CENTER;
            foreach (var node in tile.elements ("buttons")) {
                if (node.get_node_type () != Json.NodeType.OBJECT) {
                    warning ("config: \"buttons\" must be a list of objects");
                    continue;
                }
                var entry = new Settings (node.get_object ());
                var button = new Gtk.Button ();
                var icon = new Icon ();
                icon.show_icon (entry.text ("icon"));
                button.child = icon;
                button.set_data<int> ("index", entries.length);
                button.clicked.connect (on_clicked);
                append (button);
                entries += entry;
                widgets += button;
            }
        }

        // A button's icon can follow the state, like play and pause.
        public void show_output (Output? output) {
            for (int i = 0; i < entries.length; i++) {
                var icon = (Icon) widgets[i].child;
                icon.show_icon (output != null
                    ? output.resolve (entries[i], "icon") : entries[i].text ("icon"));
            }
        }

        private void on_clicked (Gtk.Button button) {
            picked (entries[button.get_data<int> ("index")]);
        }
    }
}
