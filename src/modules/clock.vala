// A label showing the current time or date, refreshed as often as its format can change.
namespace Island {
    public class ClockModule : Module {
        private Gtk.Label label = new Gtk.Label ("");
        private string format;
        private uint timer = 0;
        private bool by_second;
        // Timers stand still while the machine sleeps, so waking up is heard from logind.
        private DBusConnection? system = null;
        private uint wake = 0;

        public ClockModule (string format) {
            this.format = format;
            by_second = shows_seconds (format);
            label.hexpand = true;
            // A long date takes two lines of its tile rather than running past the edge.
            label.wrap = true;
            label.wrap_mode = Pango.WrapMode.WORD_CHAR;
            label.justify = Gtk.Justification.CENTER;
            label.lines = 2;
            label.ellipsize = Pango.EllipsizeMode.END;
            append (label);
        }

        protected override void attach () {
            // Its size is needed before it is ever seen.
            show_time ();
            if (shown) {
                start ();
            }
        }

        protected override void detach () {
            stop ();
        }

        // Nothing runs while it can't be seen.
        protected override void shown_changed () {
            if (shown && root != null) {
                start ();
            } else {
                stop ();
            }
        }

        private void start () {
            tick ();
            listen.begin ();
        }

        private void stop () {
            if (timer != 0) {
                Source.remove (timer);
                timer = 0;
            }
            if (wake != 0) {
                system.signal_unsubscribe (wake);
                wake = 0;
            }
        }

        private async void listen () {
            try {
                system = yield Bus.get (BusType.SYSTEM);
            } catch (IOError error) {
                warning ("clock: %s", error.message);
                return;
            }
            // It may have gone out of sight, or started listening, while waiting.
            if (shown && root != null && wake == 0) {
                wake = system.signal_subscribe ("org.freedesktop.login1",
                    "org.freedesktop.login1.Manager", "PrepareForSleep",
                    "/org/freedesktop/login1", null, DBusSignalFlags.NONE, on_sleep);
            }
        }

        private void on_sleep (DBusConnection bus, string? sender, string path, string iface,
            string signal_name, Variant parameters) {
            // False once the machine is awake again.
            if (parameters.is_of_type (new VariantType ("(b)"))
                && !parameters.get_child_value (0).get_boolean ()) {
                tick ();
            }
        }

        // True if the text differs one second later, as with "%H:%M:%S".
        public static bool shows_seconds (string format) {
            var start = new DateTime.utc (2000, 1, 1, 0, 0, 0);
            return start.format (format) != start.add_seconds (1).format (format);
        }

        private void show_time () {
            var text = new DateTime.now_local ().format (format) ?? "";
            if (label.label != text) {
                label.label = text;
                content_changed ();
            }
        }

        // Shows the time, then sleeps until the next full minute, or second if the format
        // shows those.
        private void tick () {
            if (timer != 0) {
                Source.remove (timer);
            }
            show_time ();
            var now = new DateTime.now_local ();
            if (by_second) {
                timer = Timeout.add (1000 - now.get_microsecond () / 1000, on_due);
            } else {
                timer = Timeout.add_seconds (60 - now.get_second (), on_due);
            }
        }

        private bool on_due () {
            // This one is over, so there is nothing for tick to remove.
            timer = 0;
            tick ();
            return Source.REMOVE;
        }
    }
}
