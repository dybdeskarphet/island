// The block most modules are made of: an icon, a title and a subtitle, which can follow a state.
namespace Island {
    public class TileModule : CustomModule {
        private const int MAX_CHARACTERS = 40;

        private Icon icon = new Icon ();
        private Gtk.Label title = new Gtk.Label ("");
        private Gtk.Label subtitle = new Gtk.Label ("");
        private Gtk.Box text = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Gtk.Box content = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Gtk.Image image = new Gtk.Image ();
        private TileButtons? buttons = null;
        private string[] state_classes = {};

        public TileModule (Settings settings) {
            this.settings = settings;
            content.add_css_class ("content");
            content.hexpand = true;
            content.halign = Gtk.Align.CENTER;
            content.valign = Gtk.Align.CENTER;
            title.add_css_class ("tile-title");
            subtitle.add_css_class ("subtitle");
            text.valign = Gtk.Align.CENTER;
            text.append (title);
            text.append (subtitle);
            image.add_css_class ("image");
            image.visible = false;
            content.append (image);
            content.append (icon);
            content.append (text);
            append (content);
            if (settings.has ("buttons")) {
                buttons = new TileButtons (settings);
                buttons.picked.connect (on_button);
                content.append (buttons);
                content.halign = Gtk.Align.FILL;
                text.hexpand = true;
            }
        }

        // Called once the size is known. "layout" puts the icon above the text ("column") or
        // beside it ("row"). Without it, narrow and tall tiles stack and wide ones don't.
        public void arrange () {
            var layout = settings.text ("layout");
            if (layout != "" && layout != "row" && layout != "column") {
                warning ("config: \"layout\" is \"row\" or \"column\", not \"%s\"", layout);
                layout = "";
            }
            bool stacked = layout == "" ? columns == 1 || rows > 1 : layout == "column";
            content.orientation = stacked
                ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL;
            foreach (unowned Gtk.Label label in new Gtk.Label[] { title, subtitle }) {
                label.ellipsize = Pango.EllipsizeMode.END;
                label.max_width_chars = MAX_CHARACTERS;
                label.xalign = stacked ? 0.5f : 0;
            }
            // There is no room for a second line under an icon in one cell.
            subtitle.set_data<bool> ("cramped", columns == 1 && rows == 1);
            show_state (null);
        }

        // In the idle pill there is only room for one line.
        public void arrange_in_bar () {
            content.orientation = Gtk.Orientation.HORIZONTAL;
            subtitle.set_data<bool> ("cramped", true);
            show_state (null);
        }

        protected override void show_output (Output output) {
            show_state (output);
        }

        private void on_button (Settings button) {
            var state = source != null && source.output != null
                ? source.output.state_of (button) : null;
            var chosen = state != null && state.has ("on-click") ? state : button;
            if (chosen.has ("on-click")) {
                run_action (chosen.text ("on-click"));
            } else if (source != null) {
                source.run (button.text ("action"));
            }
        }

        private void show_state (Output? output) {
            icon.show_icon (shown_setting ("icon", output));
            var path = shown_setting ("image", output);
            image.visible = path != "";
            if (image.visible) {
                image.set_from_file (path);
                icon.visible = false;
            }
            if (buttons != null) {
                buttons.show_output (output);
            }
            title.label = shown_setting ("title", output);
            // A module with only a command shows what the command prints.
            if (title.label == "" && output != null && !describes_itself ()) {
                title.label = output.text;
            }
            subtitle.label = shown_setting ("subtitle", output);
            title.visible = title.label != "";
            subtitle.visible = subtitle.label != "" && !subtitle.get_data<bool> ("cramped");
            text.visible = title.visible || subtitle.visible;

            foreach (unowned string css_class in state_classes) {
                remove_css_class (css_class);
            }
            state_classes = classes_of_state (output);
            foreach (unowned string css_class in state_classes) {
                add_css_class (css_class);
            }
        }

        private bool describes_itself () {
            return settings.has ("icon") || settings.has ("states");
        }

        private string[] classes_of_state (Output? output) {
            string[] classes = {};
            if (output == null) {
                return classes;
            }
            var state = output.state_of (settings);
            if (state != null) {
                classes += output.state_name ();
                foreach (unowned string css_class in state.classes ()) {
                    classes += css_class;
                }
            }
            if (output.active) {
                classes += "active";
            }
            return classes;
        }
    }
}
