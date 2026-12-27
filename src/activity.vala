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
        private int popup_width;
        private int grid_width;
        private Alert? shown = null;
        private ulong handler = 0;

        public Activity (Pill pill, Alerts alerts, Config config) {
            this.alerts = alerts;
            popup_width = config.popup_width;
            grid_width = config.columns * (config.cell_size + config.gap) - config.gap;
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
            var card = card_of (alert);
            card.add_css_class ("popup");
            popup.append (new Clamp (card, popup_width));
            shown = alert;
            start_timer ();
        }

        private void start_timer () {
            cancel ();
            if (shown.duration_ms == 0) {
                return;
            }
            timer = Timeout.add (shown.duration_ms, () => {
                timer = 0;
                finished ();
                return Source.REMOVE;
            });
        }

        private static Card card_of (Alert alert) {
            var card = new Card (alert.parts);
            card.set_wrap (alert.wrap);
            card.buttons.set_entries (alert.buttons);
            card.update (alert.view);
            card.add_css_class (alert.name);
            foreach (unowned string extra in alert.view.classes) {
                card.add_css_class (extra);
            }
            return card;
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
                var icon = new Icon ();
                icon.show_icon (alert.view.icon);
                icon.add_css_class ("alert-icon");
                icon.add_css_class (alert.name);
                foreach (unowned string extra in alert.view.classes) {
                    icon.add_css_class (extra);
                }
                icons.append (icon);

                var banner = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                banner.add_css_class ("tile");
                banner.add_css_class ("banner");
                banner.append (card_of (alert));
                // Never wider than the grid under it.
                banners.append (new Clamp (banner, grid_width));
            }
            icons.visible = active.length () > 0;
            banners.visible = active.length () > 0;
            changed ();
        }

        private static void clear (Gtk.Box box) {
            while (box.get_first_child () != null) {
                box.remove (box.get_first_child ());
            }
        }
    }
}
