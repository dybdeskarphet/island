// Tells when the pointer is on the island, and when it has been gone for a while.
namespace Island {
    public class Hover : Object {
        private const int CATCH_UP_MS = 3000;

        public signal void entered ();
        // The pointer has stayed away for the whole delay.
        public signal void gone ();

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
                    entered ();
                } else {
                    schedule ();
                }
            }
        }

        private bool is_pinned = false;
        // Weak, because the window owns this object.
        private weak Gtk.Widget surface;
        private Niri? niri = null;
        private string output = "";
        private ulong handler = 0;
        private int delay_ms;
        private uint timer = 0;
        private bool pointer_inside = false;
        // The island is moving out from under the pointer, which is not the pointer leaving.
        private bool excused = false;

        public Hover (Gtk.Widget surface, int delay_ms) {
            this.surface = surface;
            this.delay_ms = delay_ms;

            // The pointer only "enters" inside the input region, so the hotspot is enough.
            var motion = new Gtk.EventControllerMotion ();
            motion.enter.connect (() => {
                pointer_inside = true;
                excused = false;
                cancel ();
                entered ();
            });
            motion.leave.connect (() => {
                pointer_inside = false;
                schedule ();
            });
            surface.add_controller (motion);
        }

        // Gives the pointer time to catch up with an island that is about to shrink.
        public void excuse () {
            excused = true;
        }

        // Keeps the island out while its monitor shows no window.
        public void pin_when_empty (Niri niri, string output) {
            this.niri = niri;
            this.output = output;
            handler = niri.changed.connect (follow_windows);
            follow_windows ();
        }

        public void close () {
            cancel ();
            if (niri != null) {
                niri.disconnect (handler);
            }
        }

        private void follow_windows () {
            bool empty = niri.is_empty (output);
            if (empty) {
                surface.add_css_class ("empty");
            } else {
                surface.remove_css_class ("empty");
            }
            pinned = empty;
        }

        // "at_least" holds the island out longer than the usual delay.
        public void schedule (int at_least = 0) {
            cancel ();
            if (pointer_inside || pinned) {
                return;
            }
            int delay = int.max (at_least, excused ? int.max (delay_ms, CATCH_UP_MS) : delay_ms);
            timer = Timeout.add (delay, () => {
                timer = 0;
                gone ();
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
