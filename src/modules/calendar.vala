// The month, with today selected. With "exec" or "source" it marks the days that have rows and
// lists those of the day picked.
namespace Island {
    public class CalendarModule : Module {
        private Gtk.Calendar calendar = new Gtk.Calendar ();
        private Provider? source = null;
        private DayProvider? day = null;
        private ListModule? list = null;
        private ulong handler = 0;

        public CalendarModule (Settings? settings, Provider? source) {
            orientation = Gtk.Orientation.VERTICAL;
            calendar.hexpand = true;
            append (calendar);
            if (source == null) {
                return;
            }
            this.source = source;
            day = new DayProvider (source);
            list = new ListModule (settings, day);
            list.add_css_class ("list");
            list.add_css_class ("events");
            list.content_changed.connect (on_list_changed);
            append (list);
            calendar.day_selected.connect (on_day_changed);
            calendar.notify["month"].connect (on_day_changed);
            calendar.notify["year"].connect (on_day_changed);
        }

        public override bool ready {
            get { return list == null || list.ready; }
        }

        // Keeps a click on a day from reaching the island.
        protected override bool handles_click {
            get { return true; }
        }

        protected override void attach () {
            if (source == null || handler != 0) {
                return;
            }
            handler = source.updated.connect (mark);
            day.open ();
            on_day_changed ();
        }

        protected override void detach () {
            if (handler != 0) {
                source.disconnect (handler);
                handler = 0;
                day.close ();
            }
        }

        protected override void shown_changed () {
            // One that stays on the island was made on some earlier day.
            if (shown) {
                // GTK renamed this, and each version has only one of the two without complaint.
#if GTK_4_20
                calendar.set_date (new DateTime.now_local ());
#else
                calendar.select_day (new DateTime.now_local ());
#endif
                if (day != null) {
                    on_day_changed ();
                }
            }
            if (list != null) {
                list.shown = shown;
            }
        }

        private void on_day_changed () {
            day.show_day (calendar.get_date ().format ("%Y-%m-%d"));
            mark ();
        }

        // Marks the days of the month on show that have rows.
        private void mark () {
            calendar.clear_marks ();
            if (source.output == null) {
                return;
            }
            var month = calendar.get_date ().format ("%Y-%m-");
            foreach (unowned Settings item in source.output.items) {
                var date = item.text ("date");
                if (!date.has_prefix (month)) {
                    continue;
                }
                int number = int.parse (date.substring (month.length));
                if (number >= 1 && number <= 31) {
                    calendar.mark_day (number);
                }
            }
        }

        private void on_list_changed () {
            content_changed ();
        }
    }
}
