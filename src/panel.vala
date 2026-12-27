// The open island: a grid of tiles, and the pages that tiles can open.
namespace Island {
    // What one page showed, so that it can be shown again.
    private class Page : Object {
        public string[] names;
        public int height;

        public Page (string[] names, int height) {
            this.names = names;
            this.height = height;
        }
    }

    public class Panel : Object {
        // A tile inside may now need more or less room.
        public signal void changed ();

        private Services services;
        private string output;
        private TileGrid home;
        private Gtk.Box page = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private TileGrid page_grid;
        private Gtk.Box page_header = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Module[] home_tiles = {};
        private Module[] page_tiles = {};
        private bool is_shown = false;
        private Page? current = null;
        // The pages that led to the current one, oldest first.
        private GenericArray<Page> history = new GenericArray<Page> ();

        public Panel (Gtk.Box parent, Services services, string output) {
            this.services = services;
            this.output = output;
            var config = services.config;
            home = new TileGrid (config.columns, config.cell_size, config.gap);
            page_grid = new TileGrid (config.columns, config.cell_size, config.gap);

            var back_button = back_button_of (config);
            back_button.halign = Gtk.Align.START;
            back_button.clicked.connect (on_back_clicked);
            page_grid.vexpand = true;
            page.add_css_class ("page");
            var top = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            top.add_css_class ("page-header");
            top.append (back_button);
            page_header.hexpand = true;
            top.append (page_header);
            page.append (top);
            page.append (page_grid);
            page.visible = false;

            parent.append (home);
            parent.append (page);
            home_tiles = fill (home, config.expanded);
        }

        // Its look is the "back" module's: an icon, a title or both.
        private static Gtk.Button back_button_of (Config config) {
            var settings = config.modules.lookup ("back");
            var content = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            content.add_css_class ("content");
            content.halign = Gtk.Align.CENTER;
            var icon = new Icon ();
            icon.show_icon (settings.text ("icon"));
            content.append (icon);
            var title = new Gtk.Label (settings.text ("title"));
            title.visible = title.label != "";
            content.append (title);
            var button = new Gtk.Button ();
            button.child = content;
            button.add_css_class ("back");
            foreach (unowned string css_class in settings.classes ()) {
                button.add_css_class (css_class);
            }
            return button;
        }

        public bool shown {
            get { return is_shown; }
            set {
                is_shown = value;
                update_shown ();
            }
        }

        // Goes back one page. Returns false if there was none to leave.
        public bool back () {
            if (current == null) {
                return false;
            }
            if (history.length == 0) {
                reset ();
                return true;
            }
            var previous = history.get (history.length - 1);
            history.remove_index (history.length - 1);
            show_page (previous);
            return true;
        }

        public void open (string[] names) {
            // Never smaller than what it replaces, so the pointer stays on the island.
            int height;
            Gtk.Widget leaving = current == null ? (Gtk.Widget) home : page;
            leaving.measure (Gtk.Orientation.VERTICAL, -1, null, out height, null, null);
            if (current != null) {
                history.add (current);
            }
            show_page (new Page (names, height));
        }

        // Leaves all pages.
        public void reset () {
            if (current == null) {
                return;
            }
            page_grid.clear ();
            clear_header ();
            page_tiles = {};
            current = null;
            history = new GenericArray<Page> ();
            page.visible = false;
            home.visible = true;
            update_shown ();
            changed ();
        }

        private void show_page (Page next) {
            current = next;
            page_grid.clear ();
            clear_header ();
            page.set_size_request (-1, next.height);
            home.visible = false;
            page.visible = true;
            page_tiles = fill (page_grid, next.names);
            foreach (unowned Module module in page_tiles) {
                var header = module.take_header ();
                if (header != null) {
                    header.hexpand = true;
                    page_header.append (header);
                }
            }
            update_shown ();
            changed ();
        }

        private void clear_header () {
            while (page_header.get_first_child () != null) {
                page_header.remove (page_header.get_first_child ());
            }
        }

        private void on_back_clicked () {
            back ();
        }

        // Tiles on a page are only made while it is open.
        private Module[] fill (TileGrid grid, string[] names) {
            Module[] tiles = {};
            foreach (unowned string name in names) {
                var module = Module.create (name, services, output);
                if (module == null) {
                    continue;
                }
                module.add_css_class ("tile");
                if (module.opens.length > 0) {
                    module.open_requested.connect (open);
                    module.make_opener ();
                }
                module.content_changed.connect (forward);
                grid.add (module);
                tiles += module;
            }
            return tiles;
        }

        private void update_shown () {
            foreach (unowned Module module in home_tiles) {
                module.shown = is_shown && !page.visible;
            }
            foreach (unowned Module module in page_tiles) {
                module.shown = is_shown;
            }
        }

        private void forward () {
            changed ();
        }
    }
}
