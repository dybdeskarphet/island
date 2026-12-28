// A label showing the current time or date, refreshed as often as its format can change.
namespace Island {
    public class ClockModule : Module {
        private Gtk.Label label = new Gtk.Label ("");
        private string format;
        private uint timer = 0;
        private bool by_second;

        public ClockModule (string format) {
            this.format = format;
            by_second = shows_seconds (format);
            label.hexpand = true;
            append (label);
        }

        protected override void attach () {
            tick ();
        }

        protected override void detach () {
            if (timer != 0) {
                Source.remove (timer);
                timer = 0;
            }
        }

        // True if the text differs one second later, as with "%H:%M:%S".
        public static bool shows_seconds (string format) {
            var start = new DateTime.utc (2000, 1, 1, 0, 0, 0);
            return start.format (format) != start.add_seconds (1).format (format);
        }

        // Sleeps until the next full minute, or second if the format shows those.
        private void tick () {
            var now = new DateTime.now_local ();
            var text = now.format (format) ?? "";
            if (label.label != text) {
                label.label = text;
                content_changed ();
            }
            if (by_second) {
                timer = Timeout.add (1000 - now.get_microsecond () / 1000, on_due);
            } else {
                timer = Timeout.add_seconds (60 - now.get_second (), on_due);
            }
        }

        private bool on_due () {
            tick ();
            return Source.REMOVE;
        }
    }
}
