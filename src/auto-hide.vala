// Turns pointer movement into "show the island" and "hide it again".
namespace Island {
    public class AutoHide : Object {
        public signal void reveal ();
        public signal void conceal ();

        private int delay_ms;
        private uint timer = 0;
        private bool pointer_inside = false;

        public AutoHide (Gtk.Widget surface, int delay_ms) {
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
        }

        public void schedule () {
            cancel ();
            if (pointer_inside) {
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
