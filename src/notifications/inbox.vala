// What has arrived, what was read and what should pop up. Kept in memory, like mako does.
namespace Island {
    // The binding insists on an application, where the call itself takes none.
    [CCode (cname = "g_app_launch_context_get_startup_notify_id", cheader_filename = "gio/gio.h")]
    private extern string? activation_token_of (AppLaunchContext context, AppInfo? app,
        List<File>? files);

    public class Inbox : Object {
        private const string NAME = "org.freedesktop.Notifications";
        // In a flood, lists and popups are updated at most this often.
        private const int INTERVAL_MS = 100;
        // Reasons a notification closed, as the specification numbers them.
        private const uint EXPIRED = 1;
        private const uint DISMISSED = 2;
        private const uint WITHDRAWN = 3;

        // The history, the unread set or do not disturb changed.
        public signal void changed ();
        public signal void arrived (Alert alert);
        // A notification closed, so whatever still shows it should stop.
        public signal void gone (string id);

        private Niri niri;
        private NotificationServer server = new NotificationServer ();
        private Settings options = new Settings (new Json.Object ());
        // Oldest first. Closed ones stay here for "history".
        private GenericArray<Notification> all = new GenericArray<Notification> ();
        private GenericSet<uint> unread = new GenericSet<uint> (direct_hash, direct_equal);
        private uint latest = 0;
        private uint owner = 0;
        private bool is_quiet = false;
        // Running while updates are being held back, with what has to be told afterwards.
        private uint gate = 0;
        private bool stale = false;
        private Alert? waiting = null;
        private Alert? waiting_critical = null;

        public Inbox (Niri niri) {
            this.niri = niri;
            server.received.connect (on_received);
            server.withdrawn.connect (on_withdrawn);
        }

        // Takes over the notification service, or waits in line while another daemon has it.
        public void start () {
            if (owner == 0) {
                owner = Bus.own_name (BusType.SESSION, NAME, BusNameOwnerFlags.NONE,
                    on_bus_acquired, null, on_name_lost);
            }
        }

        public void configure (Settings next) {
            options = next;
            for (int i = 0; i < all.length; i++) {
                all.get (i).row = null;
            }
        }

        public bool dont_disturb {
            get { return is_quiet; }
            set {
                if (is_quiet != value) {
                    is_quiet = value;
                    update ();
                }
            }
        }

        public uint unread_count {
            get { return unread.length; }
        }

        // Those not dismissed yet, newest first, as rows of a list.
        public Json.Array items () {
            var result = new Json.Array ();
            for (int i = all.length - 1; i >= 0; i--) {
                var notification = all.get (i);
                if (notification.closed) {
                    continue;
                }
                if (notification.row != null) {
                    result.add_object_element (notification.row);
                    continue;
                }
                var data = notification.describe ();
                var view = view_of (data, options_for (data));
                data.set_string_member ("title", view.title);
                data.set_string_member ("subtitle", view.subtitle);
                data.set_string_member ("note", view.note);
                data.set_string_member ("icon", view.icon);
                data.set_boolean_member ("markup", true);
                data.set_boolean_member ("dismissible", true);
                var chosen = options_for (data);
                if (folds (chosen)) {
                    data.set_boolean_member ("fold-buttons", true);
                    data.set_array_member ("buttons", buttons_of (notification, data, chosen));
                }
                var classes = new Json.Array ();
                foreach (unowned string css_class in view.classes) {
                    classes.add_string_element (css_class);
                }
                classes.add_string_element ("notification");
                data.set_array_member ("class", classes);
                notification.row = data;
                result.add_object_element (data);
            }
            return result;
        }

        // Everything still remembered, dismissed or not, newest first.
        public Json.Array history () {
            var result = new Json.Array ();
            for (int i = all.length - 1; i >= 0; i--) {
                var notification = all.get (i);
                var data = new Json.Object ();
                data.set_int_member ("id", notification.id);
                data.set_string_member ("time", notification.time.format ("%F %T"));
                data.set_string_member ("app", NotificationRules.plain (notification.app));
                data.set_string_member ("summary",
                    NotificationRules.plain (notification.summary));
                data.set_string_member ("body", NotificationRules.plain (notification.body));
                data.set_string_member ("urgency", notification.urgency);
                data.set_string_member ("desktop-entry",
                    NotificationRules.plain (notification.desktop_entry));
                data.set_string_member ("category",
                    NotificationRules.plain (notification.category));
                data.set_boolean_member ("dismissed", notification.closed);
                result.add_object_element (data);
            }
            return result;
        }

        public void mark_read () {
            if (unread.length > 0) {
                unread.remove_all ();
                update ();
            }
        }

        // A click: show the application, run its default action if it has one, and dismiss.
        public void open (string id) {
            var notification = find (id);
            if (notification == null) {
                return;
            }
            niri.focus_app.begin ({ notification.desktop_entry, notification.app });
            if (notification.has_action ("default")) {
                run (notification, "default");
            } else {
                close (notification, DISMISSED);
            }
        }

        public void invoke (string id, string action) {
            var notification = find (id);
            if (notification != null) {
                run (notification, action);
            }
        }

        public void dismiss (string id) {
            var notification = find (id);
            if (notification != null) {
                close (notification, DISMISSED);
            }
        }

        // The one that popped up last, or else the newest.
        public void dismiss_latest () {
            var notification = find (latest.to_string ());
            for (int i = all.length - 1; notification == null && i >= 0; i--) {
                if (!all.get (i).closed) {
                    notification = all.get (i);
                }
            }
            if (notification != null) {
                close (notification, DISMISSED);
            }
        }

        public void clear () {
            for (int i = all.length - 1; i >= 0; i--) {
                // Closing a transient one removes it, so the index may have run past the end.
                if (i < all.length) {
                    close (all.get (i), DISMISSED);
                }
            }
        }

        private void run (Notification notification, string action) {
            var display = Gdk.Display.get_default ();
            // Only a real click gives the token a meaning, and the application may ignore it.
            var token = display != null
                ? activation_token_of (display.get_app_launch_context (), null, null) : null;
            if (token != null) {
                server.activation_token (notification.id, token);
            }
            server.action_invoked (notification.id, action);
            if (!notification.resident) {
                close (notification, DISMISSED);
            }
        }

        private void on_bus_acquired (DBusConnection connection) {
            try {
                connection.register_object ("/org/freedesktop/Notifications", server);
            } catch (IOError error) {
                warning ("notifications: %s", error.message);
            }
        }

        private void on_name_lost (DBusConnection? connection, string name) {
            message ("another notification daemon is running; waiting for it to stop");
        }

        private void on_received (Notification notification) {
            var previous = find_any (notification.id);
            if (previous != null) {
                forget (previous);
            }
            var data = notification.describe ();
            var chosen = options_for (data);
            if (chosen.boolean ("ignore", false)) {
                notification.forget_picture ();
                close_later (notification, DISMISSED);
                return;
            }
            all.add (notification);
            unread.add (notification.id);
            trim ();

            bool silent = is_quiet && !(notification.urgency == "critical"
                && options.boolean ("critical-while-dnd", true));
            if (silent || !chosen.boolean ("popup", true)) {
                // A transient notification is never history, so unshown means gone.
                if (notification.transient) {
                    close_later (notification, EXPIRED);
                }
            } else {
                latest = notification.id;
                pop_up (popup_of (notification, data, chosen));
            }
            update ();
        }

        // The first one shows at once. Of those that follow closely only the newest is shown,
        // and a critical one, which stays until dealt with, isn't lost to an ordinary one.
        private void pop_up (Alert alert) {
            if (gate == 0) {
                arrived (alert);
            } else if (alert.duration_ms == 0) {
                waiting_critical = alert;
            } else {
                waiting = alert;
            }
        }

        private void update () {
            if (gate != 0) {
                stale = true;
                return;
            }
            changed ();
            gate = Timeout.add (INTERVAL_MS, on_gate_open);
        }

        private bool on_gate_open () {
            gate = 0;
            var critical = waiting_critical;
            var alert = waiting;
            waiting_critical = null;
            waiting = null;
            if (critical != null && find (critical.id) != null) {
                arrived (critical);
            }
            if (alert != null && find (alert.id) != null) {
                arrived (alert);
            }
            if (stale || critical != null || alert != null) {
                stale = false;
                update ();
            }
            return Source.REMOVE;
        }

        private Alert popup_of (Notification notification, Json.Object data, Settings chosen) {
            var alert = new Alert ();
            alert.name = "notification";
            alert.id = notification.id.to_string ();
            alert.view = view_of (data, chosen);
            alert.read (chosen, 0, true);
            var listed = new Json.Object ();
            listed.set_array_member ("buttons", buttons_of (notification, data, chosen));
            alert.buttons = new Settings (listed).objects ("buttons");
            if (notification.transient && alert.duration_ms > 0) {
                close_after (notification, alert.duration_ms, EXPIRED);
            }
            return alert;
        }

        private static bool folds (Settings chosen) {
            return chosen.text ("buttons-shown") == "on-click";
        }

        // When a click only reveals the buttons, opening needs one of its own.
        private static Json.Array buttons_of (Notification notification, Json.Object data,
            Settings chosen) {
            var buttons = new Json.Array ();
            if (folds (chosen) && notification.has_action ("default")) {
                var button = new Json.Object ();
                button.set_string_member ("title", "Open");
                button.set_string_member ("action", "open");
                buttons.add_object_element (button);
            }
            foreach (var node in data.get_array_member ("buttons").get_elements ()) {
                buttons.add_element (node.copy ());
            }
            return buttons;
        }

        private Settings options_for (Json.Object data) {
            return NotificationRules.options_for (options, new Settings (data));
        }

        // The second line may carry the sender's bold and italics, so what goes into it is
        // escaped. The other lines are plain text.
        private static View view_of (Json.Object data, Settings chosen) {
            var view = View.of (chosen, null, output_of (data, false));
            view.subtitle = View.of (chosen, null, output_of (data, true)).subtitle;
            view.markup = true;
            return view;
        }

        private static Output output_of (Json.Object data, bool escaped) {
            var copy = new Json.Object ();
            foreach (unowned string key in data.get_members ()) {
                // The buttons are set on their own.
                if (key == "buttons") {
                    continue;
                }
                var node = data.dup_member (key);
                // A template may use any field, and the sender writes most of them.
                if (escaped && node.get_value_type () == typeof (string)) {
                    var text = data.get_string_member (key);
                    node.set_string (key == "body"
                        ? NotificationRules.markup (text) : Markup.escape_text (text));
                }
                copy.set_member (key, node);
            }
            var root = new Json.Node (Json.NodeType.OBJECT);
            root.set_object (copy);
            return Output.parse (Json.to_string (root, false));
        }

        private void on_withdrawn (uint32 id) {
            var notification = find_any (id);
            if (notification != null) {
                close (notification, WITHDRAWN);
            }
        }

        private void close (Notification notification, uint reason) {
            if (notification.closed) {
                return;
            }
            notification.closed = true;
            unread.remove (notification.id);
            server.notification_closed (notification.id, reason);
            gone (notification.id.to_string ());
            if (notification.transient) {
                forget (notification);
            }
            update ();
        }

        // Closing from within Notify would arrive before the sender has the id.
        private void close_later (Notification notification, uint reason) {
            Idle.add (() => {
                var latest_of_id = find_any (notification.id);
                if (latest_of_id == notification) {
                    close (notification, reason);
                } else if (latest_of_id == null) {
                    server.notification_closed (notification.id, reason);
                }
                return Source.REMOVE;
            });
        }

        // Only that one: whatever has replaced it since has its own time.
        private void close_after (Notification notification, int ms, uint reason) {
            Timeout.add (ms, () => {
                if (find_any (notification.id) == notification) {
                    close (notification, reason);
                }
                return Source.REMOVE;
            });
        }

        private void forget (Notification notification) {
            notification.forget_picture ();
            unread.remove (notification.id);
            all.remove (notification);
        }

        // An open notification with this id.
        private Notification? find (string id) {
            var notification = find_any ((uint32) uint64.parse (id));
            return notification != null && !notification.closed ? notification : null;
        }

        private Notification? find_any (uint32 id) {
            for (int i = all.length - 1; i >= 0; i--) {
                if (all.get (i).id == id) {
                    return all.get (i);
                }
            }
            return null;
        }

        private void trim () {
            var keep = (int) options.number ("history", 50, 1, 500);
            while (all.length > keep) {
                var oldest = all.get (0);
                close (oldest, EXPIRED);
                // Closing may already have removed it.
                if (all.length > 0 && all.get (0) == oldest) {
                    forget (oldest);
                }
            }
        }
    }
}
