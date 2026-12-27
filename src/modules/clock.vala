// A label showing the current time or date, refreshed once a minute.
namespace Island {
    public class ClockModule : Module {
        private Gtk.Label label = new Gtk.Label ("");
        private string format;
        private uint timer = 0;

        public ClockModule (string format, string css_class) {
            this.format = format;
            halign = Gtk.Align.CENTER;
            add_css_class (css_class);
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

        // Sleeps until the next full minute.
        private void tick () {
            var now = new DateTime.now_local ();
            var text = now.format (format) ?? "";
            if (label.label != text) {
                label.label = text;
                content_changed ();
            }
            timer = Timeout.add_seconds (60 - now.get_second (), () => {
                tick ();
                return Source.REMOVE;
            });
        }
    }
}
