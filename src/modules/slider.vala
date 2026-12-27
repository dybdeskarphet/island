// A slider whose position comes from a command, and which runs one when dragged.
namespace Island {
    public class SliderModule : CustomModule {
        // Dragging would otherwise start a process for every pixel.
        private const int SEND_INTERVAL_MS = 100;

        private PillSlider slider;
        private double min;
        private double max;
        private double wanted = 0;
        private bool pending = false;
        private uint timer = 0;

        public SliderModule (Settings settings, bool vertical) {
            this.settings = settings;
            min = settings.number ("min", 0, -1000000, 1000000);
            max = double.max (min + 1, settings.number ("max", 100, -1000000, 1000000));
            slider = new PillSlider (vertical);
            // In the same units as min and max. The default is a twentieth of the range.
            double step = settings.number ("step", (max - min) / 20, 0, max - min);
            slider.scroll_step = step / (max - min);
            slider.hexpand = true;
            slider.icon.show_icon (settings.text ("icon"));
            slider.moved.connect (on_moved);
            append (slider);
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_output (Output output) {
            var icon = shown_setting ("icon", output);
            slider.icon.show_icon (icon);
            // While the user is dragging, their position wins.
            if (timer == 0) {
                slider.set_fraction ((output.value - min) / (max - min));
            }
        }

        private void on_moved (double fraction) {
            wanted = min + fraction * (max - min);
            pending = true;
            if (timer == 0) {
                send ();
                timer = Timeout.add (SEND_INTERVAL_MS, send_later);
            }
        }

        private void send () {
            pending = false;
            var line = settings.text ("on-change").replace ("{}", "%.0f".printf (wanted));
            if (line != "") {
                Command.act.begin (line);
            } else if (source != null) {
                source.set_value (wanted);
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
