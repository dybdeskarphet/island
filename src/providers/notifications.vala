// The notification history and do not disturb, as sources for modules.
namespace Island {
    public class NotificationsProvider : Provider {
        private Inbox inbox;
        private ulong handler = 0;

        public NotificationsProvider (Inbox inbox) {
            this.inbox = inbox;
            handler = inbox.changed.connect (read);
            read ();
        }

        // The inbox outlives this, so the connection has to be removed by hand.
        public override void stop () {
            if (handler != 0) {
                inbox.disconnect (handler);
                handler = 0;
            }
        }

        public override void run (string action, string id = "") {
            switch (action) {
                case "pick":
                case "open":
                    inbox.open (id);
                    break;
                case "dismiss":
                    inbox.dismiss (id);
                    break;
                case "clear":
                    inbox.clear ();
                    break;
                case "shown":
                    inbox.mark_read ();
                    break;
                default:
                    if (action.has_prefix ("invoke:")) {
                        inbox.invoke (id, action.substring ("invoke:".length));
                    }
                    break;
            }
        }

        private void read () {
            var items = inbox.items ();
            var data = new Json.Object ();
            var count = items.get_length ();
            data.set_string_member ("text", count.to_string ());
            data.set_int_member ("count", count);
            data.set_int_member ("unread", inbox.unread_count);
            data.set_string_member ("state",
                inbox.unread_count > 0 ? "unread" : count > 0 ? "read" : "none");
            data.set_array_member ("items", items);
            publish (data);
        }
    }

    public class DndProvider : Provider {
        private Inbox inbox;
        private ulong handler = 0;

        public DndProvider (Inbox inbox) {
            this.inbox = inbox;
            handler = inbox.changed.connect (read);
            read ();
        }

        public override void stop () {
            if (handler != 0) {
                inbox.disconnect (handler);
                handler = 0;
            }
        }

        public override void run (string action, string id = "") {
            if (action == "toggle") {
                inbox.dont_disturb = !inbox.dont_disturb;
            }
        }

        private void read () {
            var data = new Json.Object ();
            var state = inbox.dont_disturb ? "on" : "off";
            data.set_string_member ("text", state);
            data.set_string_member ("state", state);
            data.set_boolean_member ("active", inbox.dont_disturb);
            publish (data);
        }
    }
}
