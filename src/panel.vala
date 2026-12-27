// The open island: a grid of tiles, and the pages that tiles can open.
namespace Island {
    public class Panel : Object {
        // A tile inside may now need more or less room.
        public signal void changed ();

        private Services services;
        private string output;
        private TileGrid home;
        private Gtk.Box page = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private TileGrid page_grid;
        private Module[] home_tiles = {};
        private Module[] page_tiles = {};
        private bool is_shown = false;

        public Panel (Gtk.Box parent, Services services, string output) {
            this.services = services;
            this.output = output;
            var config = services.config;
            home = new TileGrid (config.columns, config.cell_size, config.gap);
            page_grid = new TileGrid (config.columns, config.cell_size, config.gap);

            var back_button = new Gtk.Button.with_label ("‹");
            back_button.add_css_class ("back");
            back_button.halign = Gtk.Align.START;
            back_button.clicked.connect (on_back_clicked);
            page.add_css_class ("page");
            page.append (back_button);
            page.append (page_grid);
            page.visible = false;

            parent.append (home);
            parent.append (page);
            home_tiles = fill (home, config.expanded);
        }

        public bool shown {
            get { return is_shown; }
            set {
                is_shown = value;
                update_shown ();
            }
        }

        // Returns false if there was no page to leave.
        public bool back () {
            if (!page.visible) {
                return false;
            }
            page_grid.clear ();
            page_tiles = {};
            page.visible = false;
            home.visible = true;
            page.set_size_request (-1, -1);
            update_shown ();
            changed ();
            return true;
        }

        private void open (string[] names) {
            // Never smaller than the grid it replaces, so the pointer stays on the island.
            int height;
            home.measure (Gtk.Orientation.VERTICAL, -1, null, out height, null, null);
            page.set_size_request (-1, height);

            home.visible = false;
            page.visible = true;
            page_tiles = fill (page_grid, names);
            update_shown ();
            changed ();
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
