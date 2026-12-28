// Alerts on one island: the popup, and what stays on show while a condition lasts.
namespace Island {
    public class Activity : Object {
        // The popup has been up long enough.
        public signal void finished ();
        // The icons changed, so the pill may need more or less room.
        public signal void changed ();
        // The user picked something in a popup.
        public signal void acted ();

        private Gtk.Box popup;
        private Gtk.Box icons = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Gtk.Box banners = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private uint timer = 0;
        private Alerts alerts;
        private int popup_width;
        private int grid_width;
        // Where popups go while the island is open.
        private Gtk.Box inside = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Alert? shown = null;
        private Card? shown_card = null;
        // Those without a time limit, which come back after whatever interrupted them. The
        // latest is last, and shown first.
        private GenericArray<Alert> pinned = new GenericArray<Alert> ();
        private ulong handler = 0;
        private ulong retract_handler = 0;
        private ulong end_handler = 0;

        public Activity (Pill pill, Alerts alerts, Config config) {
            this.alerts = alerts;
            popup_width = config.popup_width;
            grid_width = config.columns * (config.cell_size + config.gap) - config.gap;
            popup = pill.activity_content;
            icons.add_css_class ("alerts");
            icons.visible = false;
            pill.idle_content.append (icons);
            banners.add_css_class ("banners");
            pill.expanded_body.prepend (banners);
            // At the bottom, so nothing under the pointer moves when one arrives.
            inside.add_css_class ("banners");
            inside.add_css_class ("toast");
            inside.visible = false;
            pill.expanded_content.append (inside);
            handler = alerts.changed.connect (show_icons);
            retract_handler = alerts.retracted.connect (on_retracted);
            end_handler = alerts.ended.connect (on_ended);
            // Time spent reading a popup doesn't count.
            var motion = new Gtk.EventControllerMotion ();
            motion.enter.connect (on_pointer_enter);
            motion.leave.connect (on_pointer_leave);
            popup.add_controller (motion);
            var inside_motion = new Gtk.EventControllerMotion ();
            inside_motion.enter.connect (on_pointer_enter);
            inside_motion.leave.connect (on_pointer_leave);
            inside.add_controller (inside_motion);
            show_icons ();
        }

        // The alerts outlive the island, so the connection has to be removed by hand.
        public void close () {
            alerts.disconnect (handler);
            alerts.disconnect (retract_handler);
            alerts.disconnect (end_handler);
            cancel ();
        }

        public void show (Alert alert, bool island_is_open = false) {
            clear (popup);
            clear (inside);
            inside.visible = island_is_open;
            var card = card_of (alert);
            card.add_css_class ("popup");
            var clamp = new Clamp (card, popup_width);
            // Without a source to act on, a click falls through and opens the island.
            shown_card = card;
            if (alert.buttons_folded) {
                card.fold (true);
            }
            if (alert.provider != null) {
                var click = new Gtk.GestureClick ();
                click.button = 0;
                click.pressed.connect (claim);
                click.released.connect (on_popup_clicked);
                clamp.add_controller (click);
                card.buttons.picked.connect (on_popup_button);
            }
            if (island_is_open) {
                var banner = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                banner.add_css_class ("tile");
                banner.add_css_class ("banner");
                card.hexpand = true;
                banner.append (clamp);
                inside.append (new Clamp (banner, grid_width));
                changed ();
            } else {
                popup.append (clamp);
            }
            shown = alert;
            // Whatever this takes the place of is not to come back after it.
            unpin (alert.name, alert.id);
            if (alert.duration_ms == 0 && (alert.provider != null || alert.lasting)) {
                pinned.add (alert);
            }
            start_timer ();
        }

        private void claim (Gtk.GestureClick click, int presses, double x, double y) {
            if (!Buttons.covers (click.widget, x, y)) {
                click.set_state (Gtk.EventSequenceState.CLAIMED);
            }
        }

        private void on_popup_clicked (Gtk.GestureClick click, int presses, double x, double y) {
            // It may have been withdrawn while the button was held.
            if (shown == null) {
                return;
            }
            var secondary = click.get_current_button () == Gdk.BUTTON_SECONDARY;
            if (secondary) {
                act ("dismiss");
            } else if (!shown.buttons_folded) {
                act ("pick");
            } else if (shown_card.buttons.is_empty) {
                act ("dismiss");
            } else {
                shown_card.fold (!shown_card.is_folded);
                acted ();
                changed ();
            }
        }

        private void on_popup_button (Buttons buttons, Settings button) {
            act (button.text ("action"));
        }

        // Once acted on it has been dealt with, whether or not the source removes it.
        private void act (string action) {
            var alert = shown;
            if (alert == null) {
                return;
            }
            acted ();
            alert.provider.run (action, alert.id);
            on_retracted (alert.name, alert.id);
        }

        private void on_retracted (string name, string id) {
            unpin (name, id);
            if (shown != null && shown.name == name && shown.id == id) {
                cancel ();
                leave ();
            }
        }

        private void on_ended (string name) {
            // A condition has no id.
            unpin (name, "");
            if (shown != null && shown.lasting && shown.name == name) {
                cancel ();
                leave ();
            }
        }

        // The open island shows every condition at its top, so none has to come back after.
        public void seen () {
            for (int i = (int) pinned.length - 1; i >= 0; i--) {
                if (pinned.get (i).lasting) {
                    pinned.remove_index (i);
                }
            }
        }

        // Takes away what was shown inside the open island.
        public void clear_inside () {
            if (inside.visible) {
                cancel ();
                shown = null;
                clear (inside);
                inside.visible = false;
                changed ();
            }
        }

        private void leave () {
            shown = null;
            if (inside.visible) {
                clear (inside);
                inside.visible = false;
                changed ();
                return;
            }
            if (pinned.length > 0) {
                show (pinned.get (pinned.length - 1));
                changed ();
            } else {
                finished ();
            }
        }

        private void on_pointer_enter (double x, double y) {
            cancel ();
        }

        private void on_pointer_leave () {
            if (shown != null) {
                start_timer ();
            }
        }

        private void start_timer () {
            cancel ();
            if (shown.duration_ms == 0) {
                return;
            }
            timer = Timeout.add (shown.duration_ms, () => {
                timer = 0;
                leave ();
                return Source.REMOVE;
            });
        }

        private static Card card_of (Alert alert) {
            var card = new Card (alert.parts, alert.buttons_below);
            card.set_wrap (alert.wrap);
            card.buttons.set_entries (alert.buttons);
            card.update (alert.view);
            card.add_css_class (alert.name);
            foreach (unowned string extra in alert.view.classes) {
                card.add_css_class (extra);
            }
            return card;
        }

        // Brings back the popup that waits to be dealt with, if there is one.
        public bool resume () {
            if (pinned.length == 0) {
                return false;
            }
            show (pinned.get (pinned.length - 1));
            return true;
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
            foreach (unowned Alert alert in active) {
                refresh (alert);
            }
            icons.visible = active.length () > 0;
            banners.visible = active.length () > 0;
            changed ();
        }

        // A popup that stays up, or waits to come back, has to go on saying what is true.
        private void refresh (Alert alert) {
            for (int i = 0; i < pinned.length; i++) {
                if (pinned.get (i).lasting && pinned.get (i).name == alert.name) {
                    pinned.set (i, alert);
                }
            }
            if (shown == null || !shown.lasting || shown.name != alert.name) {
                return;
            }
            foreach (unowned string css_class in shown.view.classes) {
                shown_card.remove_css_class (css_class);
            }
            foreach (unowned string css_class in alert.view.classes) {
                shown_card.add_css_class (css_class);
            }
            shown = alert;
            shown_card.update (alert.view);
        }

        private void unpin (string name, string id) {
            for (int i = (int) pinned.length - 1; i >= 0; i--) {
                if (pinned.get (i).name == name && pinned.get (i).id == id) {
                    pinned.remove_index (i);
                }
            }
        }

        private static void clear (Gtk.Box box) {
            while (box.get_first_child () != null) {
                box.remove (box.get_first_child ());
            }
        }
    }
}
