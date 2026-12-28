// An icon or picture, a bar, two lines of text and buttons. Tiles, popups, alerts and list rows
// are all made of this.
namespace Island {
    public class Card : Gtk.Box {
        public Buttons buttons { get; private set; default = new Buttons (); }
        // Set where there is no room for a second line.
        public bool single_line = false;

        private bool buttons_below;
        private bool folded = false;
        // Which picture is loaded, so an update doesn't read the same file again.
        private string shown_picture = "";
        private bool has_picture = false;
        private Gtk.Box symbol = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Icon icon = new Icon ();
        private Gtk.Image image = new Gtk.Image ();
        private PillSlider bar = new PillSlider (false);
        private Gtk.Box text = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Gtk.Box heading = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Gtk.Label title = new Gtk.Label ("");
        private Gtk.Label note = new Gtk.Label ("");
        private Gtk.Label subtitle = new Gtk.Label ("");

        // "buttons_below" puts the buttons under the text instead of beside it.
        public Card (string[] parts, bool buttons_below = false) {
            this.buttons_below = buttons_below;
            add_css_class ("content");
            hexpand = true;
            halign = Gtk.Align.CENTER;
            valign = Gtk.Align.CENTER;

            image.add_css_class ("image");
            // So the rounded corners in style.css cut the picture.
            image.overflow = Gtk.Overflow.HIDDEN;
            image.visible = false;
            symbol.add_css_class ("symbol");
            symbol.halign = Gtk.Align.CENTER;
            symbol.valign = Gtk.Align.CENTER;
            // The children expand to centre themselves, which mustn't widen this.
            symbol.hexpand = false;
            // So rounded corners in style.css cut the picture too.
            symbol.overflow = Gtk.Overflow.HIDDEN;
            symbol.append (image);
            symbol.append (icon);
            // Expanding centres them in the circle that style.css may draw.
            image.hexpand = true;
            image.halign = Gtk.Align.CENTER;
            icon.hexpand = true;

            bar.add_css_class ("card-bar");
            bar.can_target = false;
            bar.valign = Gtk.Align.CENTER;
            bar.icon.visible = false;
            bar.visible = false;

            title.add_css_class ("tile-title");
            note.add_css_class ("note");
            subtitle.add_css_class ("subtitle");
            foreach (unowned Gtk.Label label in new Gtk.Label[] { title, note, subtitle }) {
                label.ellipsize = Pango.EllipsizeMode.END;
                label.xalign = 0;
                label.visible = false;
            }
            title.hexpand = true;
            heading.add_css_class ("title-row");
            heading.append (title);
            text.append (heading);
            text.append (subtitle);
            text.valign = Gtk.Align.CENTER;

            foreach (unowned string part in parts) {
                var widget = part_named (part);
                // Named twice, or as both "bar" and "meter": the first place counts.
                if (widget == null || widget.parent != null) {
                    continue;
                }
                if (part == "meter") {
                    // The bar under the text, across its whole width.
                    bar.add_css_class ("meter");
                    text.append (bar);
                } else if (widget == buttons && buttons_below) {
                    buttons.halign = Gtk.Align.START;
                    text.append (buttons);
                } else {
                    append (widget);
                }
            }
            // Unless "parts" gives it a place of its own, the note ends the first line.
            if (note.parent == null) {
                heading.append (note);
            }
        }

        // Folded buttons stay out of sight until the card is clicked.
        public bool is_folded {
            get { return folded; }
        }

        public void fold (bool value) {
            folded = value;
            buttons.visible = !folded && !buttons.is_empty;
            show_text ();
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
            image.visible = show_picture (view.image);
            icon.show_icon (image.visible ? "" : view.icon);
            symbol.visible = image.visible || icon.visible;
            bar.visible = view.value >= 0;
            bar.set_fraction (view.value);
            title.label = view.title;
            note.label = view.note;
            subtitle.use_markup = view.markup;
            subtitle.label = view.subtitle;
            title.visible = view.title != "";
            note.visible = view.note != "" && !single_line;
            heading.visible = title.visible || note.visible;
            subtitle.visible = view.subtitle != "" && !single_line;
            show_text ();
        }

        private void show_text () {
            text.visible = heading.visible || subtitle.visible
                || (buttons_below && buttons.visible);
        }

        // A picture held in memory, a file, or the name of an icon the theme has.
        private bool show_picture (string name) {
            if (name != shown_picture) {
                shown_picture = name;
                has_picture = load_picture (name);
            }
            return has_picture;
        }

        private bool load_picture (string name) {
            if (name.has_prefix (Pictures.PREFIX)) {
                var picture = Pictures.find (name);
                image.set_from_paintable (picture);
                return picture != null;
            }
            var file = name.has_prefix ("/") ? name : IconFiles.find (name);
            if (file != null) {
                var thumbnail = Pictures.thumbnail (file);
                image.set_from_paintable (thumbnail);
                return thumbnail != null;
            }
            if (name != "" && Gtk.IconTheme.get_for_display (get_display ()).has_icon (name)) {
                image.set_from_icon_name (name);
                return true;
            }
            return false;
        }

        private Gtk.Widget? part_named (string part) {
            switch (part) {
                case "icon":
                    return symbol;
                case "bar":
                case "meter":
                    return bar;
                case "note":
                    return note;
                case "text":
                    return text;
                case "buttons":
                    return buttons;
                default:
                    warning (
                        "config: \"parts\" doesn't know \"%s\"",
                        part);
                    return null;
            }
        }
    }
}
