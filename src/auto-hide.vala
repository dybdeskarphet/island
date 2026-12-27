// Turns pointer movement into "show the island" and "hide it again".
namespace Island {
    public class AutoHide : Object {
        public signal void reveal ();
        public signal void conceal ();

        // While pinned the island stays out, whatever the pointer does.
        public bool pinned {
            get { return is_pinned; }
            set {
                if (is_pinned == value) {
                    return;
                }
                is_pinned = value;
                if (value) {
                    cancel ();
                    reveal ();
                } else {
                    schedule ();
                }
            }
        }

        private bool is_pinned = false;
        private Gtk.Widget surface;
        private int delay_ms;
        private uint timer = 0;
        private bool pointer_inside = false;

        public AutoHide (Gtk.Widget surface, int delay_ms) {
            this.surface = surface;
            this.delay_ms = delay_ms;

            // The pointer only "enters" inside the input region, so the hotspot is enough.
            var motion = new Gtk.EventControllerMotion ();
            motion.enter.connect (() => {
                pointer_inside = true;
                cancel ();
                reveal ();
            });
            motion.leave.connect (() => {
                pointer_inside = false;
                schedule ();
            });
            surface.add_controller (motion);
            surface.unrealize.connect (() => cancel ());
        }

        // Keeps the island out while its monitor shows no window.
        public void pin_when_empty (Niri niri, string output) {
            var handler = niri.changed.connect (() => follow (niri.is_empty (output)));
            surface.unrealize.connect (() => niri.disconnect (handler));
            follow (niri.is_empty (output));
        }

        private void follow (bool empty) {
            if (empty) {
                surface.add_css_class ("empty");
            } else {
                surface.remove_css_class ("empty");
            }
            pinned = empty;
        }

        public void schedule () {
            cancel ();
            if (pointer_inside || pinned) {
                return;
            }
            timer = Timeout.add (delay_ms, () => {
                timer = 0;
                conceal ();
                return Source.REMOVE;
            });
        }

        public void cancel () {
            if (timer != 0) {
                Source.remove (timer);
                timer = 0;
            }
        }
    }
}
