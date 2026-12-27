// Turns a notification into the data that cards and rules read.
namespace Island {
    public class Message : Object {
        public static Json.Object describe (AstalNotifd.Notification notification) {
            var data = new Json.Object ();
            var app = notification.app_name ?? "";
            data.set_string_member ("id", notification.id.to_string ());
            data.set_string_member ("app", app);
            data.set_string_member ("desktop-entry", notification.desktop_entry ?? "");
            data.set_string_member ("category", notification.category ?? "");
            data.set_string_member ("summary", NotificationRules.plain (notification.summary));
            data.set_string_member ("body", NotificationRules.plain (notification.body));
            data.set_string_member ("time",
                new DateTime.from_unix_local (notification.time).format ("%H:%M"));
            // The urgency is the state, so "states" and CSS classes work as for any module.
            data.set_string_member ("state", urgency_of (notification));
            // So style.css can tell applications apart.
            data.set_string_member ("class", css_name (app));
            var image = image_of (notification);
            if (image != "") {
                data.set_string_member ("image", image);
            }
            var value = notification.hints.lookup_value ("value", VariantType.INT32);
            if (value != null) {
                data.set_int_member ("value", value.get_int32 ());
            }
            data.set_array_member ("buttons", buttons_of (notification));
            return data;
        }

        public static bool has_action (AstalNotifd.Notification notification, string id) {
            foreach (unowned AstalNotifd.Action action in notification.actions) {
                if (action.id == id) {
                    return true;
                }
            }
            return false;
        }

        private static string urgency_of (AstalNotifd.Notification notification) {
            switch (notification.urgency) {
                case AstalNotifd.Urgency.LOW:
                    return "low";
                case AstalNotifd.Urgency.CRITICAL:
                    return "critical";
                default:
                    return "normal";
            }
        }

        private static string css_name (string app) {
            var name = new StringBuilder ();
            foreach (var letter in app.down ().to_utf8 ()) {
                name.append_c (letter.isalnum () ? letter : '-');
            }
            return name.str;
        }

        // A picture sent with it, or the application's icon, as a path or an icon name.
        private static string image_of (AstalNotifd.Notification notification) {
            string[] candidates = { notification.image ?? "", notification.app_icon ?? "" };
            var entry = notification.desktop_entry ?? "";
            if (entry != "") {
                var info = new DesktopAppInfo (entry + ".desktop");
                var icon = info != null ? info.get_icon () : null;
                if (icon != null) {
                    candidates += icon.to_string ();
                }
            }
            foreach (unowned string candidate in candidates) {
                if (candidate.has_prefix ("file://")) {
                    var path = File.new_for_uri (candidate).get_path ();
                    if (path != null) {
                        return path;
                    }
                } else if (candidate != "") {
                    return candidate;
                }
            }
            return "";
        }

        // The "default" action is what a click does, so it gets no button.
        private static Json.Array buttons_of (AstalNotifd.Notification notification) {
            var buttons = new Json.Array ();
            foreach (unowned AstalNotifd.Action action in notification.actions) {
                if (action.id == "default" || action.label == "") {
                    continue;
                }
                var button = new Json.Object ();
                button.set_string_member ("title", action.label);
                button.set_string_member ("action", "invoke:" + action.id);
                buttons.add_object_element (button);
            }
            return buttons;
        }
    }
}
