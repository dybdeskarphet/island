// The org.freedesktop.Notifications service, as applications see it on the session bus.
namespace Island {
    [DBus (name = "org.freedesktop.Notifications")]
    public class NotificationServer : Object {
        public signal void notification_closed (uint32 id, uint32 reason);
        public signal void action_invoked (uint32 id, string action_key);
        // Lets the application raise its window when the user picked its notification.
        public signal void activation_token (uint32 id, string activation_token);

        [DBus (visible = false)]
        public signal void received (Notification notification);
        [DBus (visible = false)]
        public signal void withdrawn (uint32 id);

        private uint32 last_id = 0;

        [DBus (name = "Notify")]
        public uint32 receive (string app_name, uint32 replaces_id, string app_icon,
            string summary, string body, string[] actions, HashTable<string, Variant> hints,
            int32 expire_timeout) throws DBusError, IOError {
            var id = replaces_id;
            if (id == 0) {
                // Zero means "none" to applications.
                id = last_id == uint32.MAX ? 1 : last_id + 1;
                last_id = id;
            } else if (id < int32.MAX) {
                // One from before a restart must not be given out again. A made-up huge one is
                // not allowed to use up the numbers.
                last_id = uint32.max (last_id, id);
            }
            var notification = new Notification (id, app_name, app_icon, summary, body);
            notification.keep_actions (actions);
            notification.expire_timeout = expire_timeout;
            notification.read_hints (hints);
            received (notification);
            return id;
        }

        public void close_notification (uint32 id) throws DBusError, IOError {
            withdrawn (id);
        }

        public string[] get_capabilities () throws DBusError, IOError {
            return { "actions", "body", "body-markup", "icon-static", "persistence" };
        }

        public void get_server_information (out string name, out string vendor,
            out string version, out string spec_version) throws DBusError, IOError {
            name = "island";
            vendor = "island";
            version = VERSION;
            spec_version = "1.2";
        }
    }
}
