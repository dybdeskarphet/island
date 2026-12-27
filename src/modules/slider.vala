// A slider whose position comes from a command, and which runs one when dragged.
namespace Island {
    public class SliderModule : CustomModule {
        // Dragging would otherwise start a process for every pixel.
        private const int SEND_INTERVAL_MS = 100;

        private Gtk.Scale scale;
        private double wanted = 0;
        private bool pending = false;
        private uint timer = 0;

        public SliderModule (Settings settings) {
            this.settings = settings;
            double min = settings.number ("min", 0, -1000000, 1000000);
            double max = settings.number ("max", 100, -1000000, 1000000);
            scale = new Gtk.Scale.with_range (Gtk.Orientation.HORIZONTAL, min, double.max (
                min + 1, max), 1);
            scale.draw_value = false;
            scale.hexpand = true;
            scale.change_value.connect (on_change_value);
            append (scale);
        }

        protected override void show_output (Output output) {
            // While the user is dragging, their position wins.
            if (timer == 0) {
                scale.set_value (output.value);
            }
        }

        private bool on_change_value (Gtk.ScrollType type, double value) {
            var range = scale.adjustment;
            wanted = value.clamp (range.lower, range.upper);
            pending = true;
            if (timer == 0) {
                send ();
                timer = Timeout.add (SEND_INTERVAL_MS, send_later);
            }
            return false;
        }

        private void send () {
            pending = false;
            var line = settings.text ("on-change").replace ("{}", "%.0f".printf (wanted));
            if (line != "") {
                Command.act.begin (line);
            }
        }

        private bool send_later () {
            if (pending) {
                send ();
                return Source.CONTINUE;
            }
            timer = 0;
            return Source.REMOVE;
        }
    }
}
