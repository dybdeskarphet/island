// The modules of one island: puts them into the pill and tells them when they are on screen.
namespace Island {
    public class Contents : Object {
        // Some module may now need more or less room.
        public signal void changed ();
        // A module in the closed pill asks for a page, or one in the open island is done with it.
        public signal void page_requested (string[] names);
        public signal void close_requested ();

        private Module[] idle = {};
        private Panel panel;
        private Pill pill;

        public Contents (Pill pill, Services services, string output) {
            this.pill = pill;
            foreach (unowned string name in services.config.idle) {
                var module = ModuleFactory.create (name, services, output);
                if (module != null) {
                    var tile = module as TileModule;
                    if (tile != null) {
                        tile.arrange_in_bar ();
                    }
                    pill.idle_content.append (module);
                    module.content_changed.connect (forward);
                    module.open_requested.connect (on_page_requested);
                    idle += module;
                }
            }
            panel = new Panel (pill.expanded_body, services, output);
            panel.changed.connect (forward);
            panel.turned.connect (on_turned);
            panel.close_requested.connect (on_close_requested);
        }

        // Modules only do work while the view they are in is on screen.
        public void show_for (State state) {
            foreach (unowned Module module in idle) {
                module.shown = state == State.IDLE || state == State.ACTIVITY;
            }
            panel.shown = state == State.EXPANDED;
        }

        // Goes back one page, if one is open.
        public bool back () {
            return panel.back ();
        }

        public void open (string[] names) {
            panel.open (names);
        }

        // Returns the open island to its first page.
        public void reset () {
            pill.scroll_to_top ();
            panel.reset ();
        }

        private void on_turned () {
            pill.scroll_to_top ();
        }

        private void on_page_requested (string[] names) {
            page_requested (names);
        }

        private void on_close_requested () {
            close_requested ();
        }

        private void forward () {
            changed ();
        }
    }
}
