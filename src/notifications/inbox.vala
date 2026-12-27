// The notification daemon: what has arrived, what was read, and what should pop up.
namespace Island {
    public class Inbox : Object {
        public const string SCHEMA = "io.astal.notifd";

        // Something in the history, the unread set or do not disturb changed.
        public signal void changed ();
        public signal void arrived (Alert alert);
        // A notification is gone, so whatever still shows it should stop.
        public signal void gone (string id);

        private AstalNotifd.Notifd? notifd = null;
        private Settings options = new Settings (new Json.Object ());
        private GenericSet<uint> unread = new GenericSet<uint> (direct_hash, direct_equal);
        private uint latest = 0;

        // Takes over the notification service, or waits in line while another daemon has it.
        // Once taken it stays taken until the island quits.
        public void start () {
            if (notifd != null) {
                return;
            }
            // GLib aborts the whole program on a missing schema.
            var schemas = SettingsSchemaSource.get_default ();
            if (schemas == null || schemas.lookup (SCHEMA, true) == null) {
                warning ("notifications are off: the %s schema is not installed", SCHEMA);
                return;
            }
            notifd = AstalNotifd.Notifd.get_default ();
            // Keeps expired notifications, for the history. The island times its own popups.
            notifd.ignore_timeout = true;
            notifd.notified.connect (on_notified);
            notifd.resolved.connect (on_resolved);
            notifd.notify["dont-disturb"].connect (on_dont_disturb);
        }

        public void configure (Settings next) {
            options = next;
        }

        public bool dont_disturb {
            get { return notifd != null && notifd.dont_disturb; }
            set {
                if (notifd != null) {
                    notifd.dont_disturb = value;
                }
            }
        }

        public uint unread_count {
            get { return unread.length; }
        }

        // Newest first.
        public Json.Array items () {
            var result = new Json.Array ();
            foreach (unowned AstalNotifd.Notification notification in sorted ()) {
                var data = Message.describe (notification);
                var chosen = NotificationRules.options_for (options, new Settings (data));
                var view = View.of (chosen, null, output_of (data));
                data.set_string_member ("title", view.title);
                data.set_string_member ("subtitle", view.subtitle);
                data.set_string_member ("icon", view.icon);
                var classes = new Json.Array ();
                foreach (unowned string css_class in view.classes) {
                    classes.add_string_element (css_class);
                }
                data.set_array_member ("class", classes);
                result.add_object_element (data);
            }
            return result;
        }

        public void mark_read () {
            if (unread.length > 0) {
                unread.remove_all ();
                changed ();
            }
        }

        // A click: the application's default action, or else just acknowledging it.
        public void open (string id) {
            var notification = find (id);
            if (notification == null) {
                return;
            }
            if (Message.has_action (notification, "default")) {
                notification.invoke ("default");
            } else {
                notification.dismiss ();
            }
        }

        public void invoke (string id, string action) {
            var notification = find (id);
            if (notification != null) {
                notification.invoke (action);
            }
        }

        public void dismiss (string id) {
            var notification = find (id);
            if (notification != null) {
                notification.dismiss ();
            }
        }

        // The one that popped up last, or else the newest.
        public void dismiss_latest () {
            var list = sorted ();
            var notification = find (latest.to_string ());
            if (notification == null && list.length () > 0) {
                notification = list.data;
            }
            if (notification != null) {
                notification.dismiss ();
            }
        }

        public void clear () {
            foreach (unowned AstalNotifd.Notification notification in sorted ()) {
                notification.dismiss ();
            }
        }

        private void on_notified (uint id, bool replaced) {
            var notification = notifd.get_notification (id);
            if (notification == null) {
                return;
            }
            var data = Message.describe (notification);
            var chosen = NotificationRules.options_for (options, new Settings (data));
            if (chosen.boolean ("ignore", false)) {
                notification.dismiss ();
                return;
            }
            unread.add (id);
            trim ();

            bool quiet = dont_disturb && !(notification.urgency == AstalNotifd.Urgency.CRITICAL
                && options.boolean ("critical-while-dnd", true));
            if (quiet || !chosen.boolean ("popup", true)) {
                // A transient notification is never history, so unshown means gone.
                if (notification.transient) {
                    notification.dismiss ();
                }
            } else {
                latest = id;
                arrived (popup_of (notification, data, chosen));
            }
            changed ();
        }

        private Alert popup_of (AstalNotifd.Notification notification, Json.Object data,
            Settings chosen) {
            var alert = new Alert ();
            alert.name = "notification";
            alert.id = notification.id.to_string ();
            alert.view = View.of (chosen, null, output_of (data));
            alert.read (chosen, 0, true);
            alert.buttons = new Settings (data).objects ("buttons");
            if (notification.transient && alert.duration_ms > 0) {
                uint id = notification.id;
                Timeout.add (alert.duration_ms, () => {
                    dismiss (id.to_string ());
                    return Source.REMOVE;
                });
            }
            return alert;
        }

        private static Output output_of (Json.Object data) {
            var copy = new Json.Object ();
            foreach (unowned string key in data.get_members ()) {
                // The buttons are set on their own, and "value" only makes a bar when sent.
                if (key != "buttons") {
                    copy.set_member (key, data.dup_member (key));
                }
            }
            var node = new Json.Node (Json.NodeType.OBJECT);
            node.set_object (copy);
            return Output.parse (Json.to_string (node, false));
        }

        private void on_resolved (uint id, AstalNotifd.ClosedReason reason) {
            unread.remove (id);
            gone (id.to_string ());
            changed ();
        }

        private void on_dont_disturb () {
            changed ();
        }

        private AstalNotifd.Notification? find (string id) {
            return notifd != null ? notifd.get_notification ((uint) uint64.parse (id)) : null;
        }

        private List<unowned AstalNotifd.Notification> sorted () {
            var result = new List<unowned AstalNotifd.Notification> ();
            if (notifd != null) {
                result = notifd.notifications.copy ();
                result.sort ((a, b) => a.time != b.time
                    ? (a.time < b.time ? 1 : -1) : (int) b.id - (int) a.id);
            }
            return (owned) result;
        }

        // Dismisses the oldest beyond the length of history the user wants.
        private void trim () {
            var keep = (uint) options.number ("history", 50, 1, 500);
            var list = sorted ();
            for (uint i = keep; i < list.length (); i++) {
                list.nth_data (i).dismiss ();
            }
        }
    }
}
