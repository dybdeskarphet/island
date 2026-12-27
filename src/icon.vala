// An icon given in the config: a symbol from a font, or a name from the icon theme.
namespace Island {
    public class Icon : Gtk.Box {
        private Gtk.Label glyph = new Gtk.Label ("");
        private Gtk.Image image = new Gtk.Image ();

        construct {
            add_css_class ("icon");
            halign = Gtk.Align.CENTER;
            valign = Gtk.Align.CENTER;
            // The children expand to centre themselves, which mustn't make the icon take room
            // from the text beside it.
            hexpand = false;
            glyph.hexpand = true;
            image.hexpand = true;
            append (glyph);
            append (image);
            show_icon ("");
        }

        public void show_icon (string icon) {
            bool themed = icon.has_suffix ("-symbolic");
            glyph.label = themed ? "" : icon;
            image.icon_name = themed ? icon : null;
            glyph.visible = !themed;
            image.visible = themed;
            visible = icon != "";
        }
    }
}
