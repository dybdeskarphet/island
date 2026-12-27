// The month, with today selected.
namespace Island {
    public class CalendarModule : Module {
        public CalendarModule () {
            var calendar = new Gtk.Calendar ();
            calendar.hexpand = true;
            append (calendar);
        }

        // Keeps a click on a day from reaching the island.
        protected override bool handles_click {
            get { return true; }
        }
    }
}
