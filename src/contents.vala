// The modules of one island: puts them into the pill and tells them when they are on screen.
namespace Island {
    public class Contents : Object {
        // Some module may now need more or less room.
        public signal void changed ();

        private Module[] idle = {};
        private Module[] expanded = {};

        public Contents (Pill pill, Services services, string output) {
            foreach (unowned string name in services.config.idle) {
                var module = add_module (services, pill.idle_content, name, output);
                if (module != null) {
                    idle += module;
                }
            }
            foreach (unowned Row row in services.config.expanded) {
                // Equal columns, so that rows line up like a grid.
                var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                box.add_css_class ("row");
                box.homogeneous = true;
                pill.expanded_content.append (box);
                foreach (unowned string name in row.names) {
                    var tile = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                    tile.add_css_class ("tile");
                    tile.homogeneous = true;
                    var module = add_module (services, tile, name, output);
                    if (module == null) {
                        continue;
                    }
                    tile.add_css_class (name);
                    // These fill their box, so style.css has to be able to tell them apart.
                    foreach (unowned string type in new string[] { "button", "toggle" }) {
                        if (module.has_css_class (type)) {
                            tile.add_css_class (type);
                        }
                    }
                    // A module with nothing to show takes its tile with it.
                    module.bind_property ("visible", tile, "visible", BindingFlags.SYNC_CREATE);
                    if (row.names.length == 1) {
                        module.bind_property ("visible", box, "visible", BindingFlags.SYNC_CREATE);
                    }
                    box.append (tile);
                    expanded += module;
                }
            }
        }

        // Modules only do work while the view they are in is on screen.
        public void show_for (State state) {
            foreach (unowned Module module in idle) {
                module.shown = state == State.IDLE || state == State.ACTIVITY;
            }
            foreach (unowned Module module in expanded) {
                module.shown = state == State.EXPANDED;
            }
        }

        private Module? add_module (Services services, Gtk.Box box, string name, string output) {
            var module = Module.create (name, services, output);
            if (module != null) {
                box.append (module);
                module.content_changed.connect (forward);
            }
            return module;
        }

        private void forward () {
            changed ();
        }
    }
}
