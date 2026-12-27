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
                var box = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                box.add_css_class ("row");
                box.halign = Gtk.Align.CENTER;
                pill.expanded_content.append (box);
                foreach (unowned string name in row.names) {
                    var module = add_module (services, box, name, output);
                    if (module != null) {
                        expanded += module;
                    }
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
