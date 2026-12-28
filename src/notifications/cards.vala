// What a notification looks like as a row of the list, on a popup and in the history.
namespace Island {
    public class NotificationCards : Object {
        public static Json.Object row (Notification notification, Json.Object data,
            Settings chosen) {
            var view = view_of (data, chosen);
            data.set_string_member ("title", view.title);
            data.set_string_member ("subtitle", view.subtitle);
            data.set_string_member ("note", view.note);
            data.set_string_member ("icon", view.icon);
            data.set_boolean_member ("markup", true);
            data.set_boolean_member ("dismissible", true);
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
            return data;
        }

        public static Json.Object history_entry (Notification notification) {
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
            return data;
        }

        private static bool folds (Settings chosen) {
            return chosen.text ("buttons-shown") == "on-click";
        }

        // When a click only reveals the buttons, opening needs one of its own.
        public static Json.Array buttons_of (Notification notification, Json.Object data,
            Settings chosen) {
            var buttons = new Json.Array ();
            if (folds (chosen) && notification.has_action ("default")) {
                var button = new Json.Object ();
                button.set_string_member ("title", chosen.text ("open-title"));
                button.set_string_member ("action", "open");
                buttons.add_object_element (button);
            }
            foreach (var node in data.get_array_member ("buttons").get_elements ()) {
                buttons.add_element (node.copy ());
            }
            return buttons;
        }

        // The second line may carry the sender's bold and italics, so what goes into it is
        // escaped. The other lines are plain text.
        public static View view_of (Json.Object data, Settings chosen) {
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
    }
}
