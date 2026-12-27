// Alerts on one island: the popup, and the icons that stay while a condition lasts.
namespace Island {
    public class Activity : Object {
        // The popup has been up long enough.
        public signal void finished ();
        // The icons changed, so the pill may need more or less room.
        public signal void changed ();

        private Gtk.Box popup;
        private Gtk.Box icons = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private uint timer = 0;
        private Alerts alerts;
        private ulong handler = 0;

        public Activity (Pill pill, Alerts alerts) {
            this.alerts = alerts;
            popup = pill.activity_content;
            icons.add_css_class ("alerts");
            icons.visible = false;
            pill.idle_content.append (icons);
            handler = alerts.changed.connect (show_icons);
            show_icons ();
        }

        // The alerts outlive the island, so the connection has to be removed by hand.
        public void close () {
            alerts.disconnect (handler);
            cancel ();
        }

        public void show (Alert alert) {
            clear (popup);
            popup.append (label (alert, alert.icon, "alert-icon"));
            popup.append (label (alert, alert.text, "alert-text"));
            cancel ();
            timer = Timeout.add (alert.duration_ms, () => {
                timer = 0;
                finished ();
                return Source.REMOVE;
            });
        }

        public void cancel () {
            if (timer != 0) {
                Source.remove (timer);
                timer = 0;
            }
        }

        private void show_icons () {
            clear (icons);
            var active = alerts.active ();
            foreach (unowned Alert alert in active) {
                icons.append (label (alert, alert.icon, "alert-icon"));
            }
            icons.visible = active.length () > 0;
            changed ();
        }

        private static Gtk.Label label (Alert alert, string text, string css_class) {
            var label = new Gtk.Label (text);
            label.add_css_class (css_class);
            label.add_css_class (alert.name);
            foreach (unowned string extra in alert.classes) {
                label.add_css_class (extra);
            }
            return label;
        }

        private static void clear (Gtk.Box box) {
            while (box.get_first_child () != null) {
                box.remove (box.get_first_child ());
            }
        }
    }
}
