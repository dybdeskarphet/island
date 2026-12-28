// Another source's rows, narrowed to those of one day.
namespace Island {
    public class DayProvider : Provider {
        private Provider all;
        private string day = "";
        private ulong handler = 0;

        public DayProvider (Provider all) {
            this.all = all;
        }

        // Takes "2026-12-31".
        public void show_day (string day) {
            this.day = day;
            narrow ();
        }

        public void open () {
            if (handler == 0) {
                handler = all.updated.connect (narrow);
                narrow ();
            }
        }

        // The other source outlives this, so the connection has to be removed by hand.
        public void close () {
            if (handler != 0) {
                all.disconnect (handler);
                handler = 0;
            }
        }

        public override void watch () {
            all.watch ();
        }

        public override void unwatch () {
            all.unwatch ();
        }

        public override void refresh () {
            all.refresh ();
        }

        public override void run (string action, string id = "") {
            all.run (action, id);
        }

        public override void enter (string id, string text) {
            all.enter (id, text);
        }

        private void narrow () {
            if (all.output == null) {
                return;
            }
            Settings[] rows = {};
            foreach (unowned Settings item in all.output.items) {
                if (item.text ("date") == day) {
                    rows += item;
                }
            }
            output = all.output.with_items (rows);
            updated ();
        }
    }
}
