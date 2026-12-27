// An icon or picture, a bar, two lines of text and buttons. Tiles, popups, alerts and list rows
// are all made of this.
namespace Island {
    public class Card : Gtk.Box {
        public Buttons buttons { get; private set; default = new Buttons (); }
        // Set where there is no room for a second line.
        public bool single_line = false;

        private Gtk.Box symbol = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Icon icon = new Icon ();
        private Gtk.Image image = new Gtk.Image ();
        private PillSlider bar = new PillSlider (false);
        private Gtk.Box text = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Gtk.Label title = new Gtk.Label ("");
        private Gtk.Label subtitle = new Gtk.Label ("");

        public Card (string[] parts) {
            add_css_class ("content");
            hexpand = true;
            halign = Gtk.Align.CENTER;
            valign = Gtk.Align.CENTER;

            image.add_css_class ("image");
            image.visible = false;
            symbol.halign = Gtk.Align.CENTER;
            symbol.append (image);
            symbol.append (icon);

            bar.add_css_class ("card-bar");
            bar.can_target = false;
            bar.valign = Gtk.Align.CENTER;
            bar.icon.visible = false;
            bar.visible = false;

            title.add_css_class ("tile-title");
            subtitle.add_css_class ("subtitle");
            foreach (unowned Gtk.Label label in new Gtk.Label[] { title, subtitle }) {
                label.ellipsize = Pango.EllipsizeMode.END;
                label.xalign = 0;
                label.visible = false;
                text.append (label);
            }
            text.valign = Gtk.Align.CENTER;

            foreach (unowned string part in parts) {
                var widget = part_named (part);
                if (widget != null && widget.parent == null) {
                    append (widget);
                }
            }
        }

        // Stacked puts the parts on top of each other and centres the text.
        public void set_stacked (bool stacked) {
            orientation = stacked ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL;
            title.xalign = stacked ? 0.5f : 0;
            subtitle.xalign = stacked ? 0.5f : 0;
        }

        // Lets the second line wrap over several lines before it is cut off.
        public void set_wrap (int lines) {
            subtitle.wrap = lines > 1;
            subtitle.wrap_mode = Pango.WrapMode.WORD_CHAR;
            subtitle.lines = lines;
        }

        // The buttons sit at the end of a full-width card.
        public void set_fill () {
            halign = Gtk.Align.FILL;
            text.hexpand = true;
        }

        public void update (View view) {
            // A path, or the name of an icon the theme has.
            if (view.image.has_prefix ("/")) {
                image.set_from_file (view.image);
                image.visible = true;
            } else if (view.image != "" && Gtk.IconTheme.get_for_display (get_display ())
                .has_icon (view.image)) {
                image.set_from_icon_name (view.image);
                image.visible = true;
            } else {
                image.visible = false;
            }
            icon.show_icon (image.visible ? "" : view.icon);
            symbol.visible = image.visible || icon.visible;
            bar.visible = view.value >= 0;
            bar.set_fraction (view.value);
            title.label = view.title;
            subtitle.label = view.subtitle;
            title.visible = view.title != "";
            subtitle.visible = view.subtitle != "" && !single_line;
            text.visible = title.visible || subtitle.visible;
        }

        private Gtk.Widget? part_named (string part) {
            switch (part) {
                case "icon":
                    return symbol;
                case "bar":
                    return bar;
                case "text":
                    return text;
                case "buttons":
                    return buttons;
                default:
                    warning ("config: \"parts\" takes icon, bar, text and buttons, not \"%s\"",
                        part);
                    return null;
            }
        }
    }
}
