// Rows made from what a command prints, such as networks or audio outputs.
namespace Island {
    public class ListModule : CustomModule {
        private const int MAX_CHARACTERS = 40;

        private Gtk.Box entries = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);

        public ListModule (Settings settings) {
            this.settings = settings;
            entries.add_css_class ("entries");
            entries.hexpand = true;
            append (entries);
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_output (Output output) {
            while (entries.get_first_child () != null) {
                entries.remove (entries.get_first_child ());
            }
            foreach (unowned ListItem item in output.items) {
                entries.append (row (item));
            }
        }

        private Gtk.Button row (ListItem item) {
            var content = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            content.add_css_class ("content");
            var icon = new Icon ();
            icon.show_icon (item.icon);
            content.append (icon);
            var title = new Gtk.Label (item.title);
            title.ellipsize = Pango.EllipsizeMode.END;
            title.max_width_chars = MAX_CHARACTERS;
            title.xalign = 0;
            title.hexpand = true;
            content.append (title);
            if (item.subtitle != "") {
                var subtitle = new Gtk.Label (item.subtitle);
                subtitle.add_css_class ("subtitle");
                content.append (subtitle);
            }

            var button = new Gtk.Button ();
            button.child = content;
            foreach (unowned string css_class in item.classes) {
                button.add_css_class (css_class);
            }
            if (item.active) {
                button.add_css_class ("active");
            }
            button.set_data<string> ("id", item.id);
            button.clicked.connect (on_picked);
            return button;
        }

        // The id is passed in the environment, never pasted into the command, because names such
        // as a network's come from strangers and could otherwise run as shell code.
        private void on_picked (Gtk.Button button) {
            var line = settings.text ("on-click");
            var id = button.get_data<string> ("id");
            if (line != "") {
                Command.act.begin (line, id, (object, result) => refresh ());
            } else if (source != null) {
                source.run ("pick", id);
            }
        }
    }
}
