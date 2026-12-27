// Alerts on one island: the popup, and what stays on show while a condition lasts.
namespace Island {
    public class Activity : Object {
        // The popup has been up long enough.
        public signal void finished ();
        // The icons changed, so the pill may need more or less room.
        public signal void changed ();

        private Gtk.Box popup;
        private Gtk.Box icons = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Gtk.Box banners = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private uint timer = 0;
        private Alerts alerts;
        private ulong handler = 0;

        public Activity (Pill pill, Alerts alerts) {
            this.alerts = alerts;
            popup = pill.activity_content;
            icons.add_css_class ("alerts");
            icons.visible = false;
            pill.idle_content.append (icons);
            banners.add_css_class ("banners");
            pill.expanded_content.prepend (banners);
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
            if (alert.image != "") {
                var image = new Gtk.Image.from_file (alert.image);
                image.add_css_class ("image");
                popup.append (image);
            } else {
                popup.append (label (alert, alert.icon, "alert-icon"));
            }
            if (alert.value >= 0) {
                popup.append (bar (alert));
            }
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
            clear (banners);
            var active = alerts.active ();
            foreach (unowned Alert alert in active) {
                icons.append (label (alert, alert.icon, "alert-icon"));
                var banner = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                banner.add_css_class ("tile");
                banner.add_css_class ("banner");
                var content = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                content.add_css_class ("banner-content");
                content.halign = Gtk.Align.CENTER;
                content.hexpand = true;
                content.append (label (alert, alert.icon, "alert-icon"));
                content.append (label (alert, alert.text, "alert-text"));
                banner.append (content);
                banners.append (banner);
            }
            icons.visible = active.length () > 0;
            banners.visible = active.length () > 0;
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

        // How far a slider stands, as a smaller pill that can't be dragged.
        private static PillSlider bar (Alert alert) {
            var bar = new PillSlider (false);
            bar.add_css_class ("popup-bar");
            bar.add_css_class (alert.name);
            bar.can_target = false;
            bar.valign = Gtk.Align.CENTER;
            bar.icon.visible = false;
            bar.set_fraction (alert.value);
            return bar;
        }

        private static void clear (Gtk.Box box) {
            while (box.get_first_child () != null) {
                box.remove (box.get_first_child ());
            }
        }
    }
}
