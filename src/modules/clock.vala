// Labels showing the current time or date, refreshed once a minute.
namespace Island {
    public class ClockModule : Gtk.Box {
        private Gtk.Label label = new Gtk.Label ("");
        private string format;
        private uint timer = 0;

        public ClockModule (string format, string css_class) {
            this.format = format;
            halign = Gtk.Align.CENTER;
            label.add_css_class (css_class);
            append (label);
            tick ();
        }

        ~ClockModule () {
            if (timer != 0) {
                Source.remove (timer);
            }
        }

        // Sleeps until the next full minute. Call it again after anything that may skew the time.
        private void tick () {
            var now = new DateTime.now_local ();
            label.label = now.format (format);
            timer = Timeout.add_seconds (60 - now.get_second (), () => {
                tick ();
                return Source.REMOVE;
            });
        }
    }
}
