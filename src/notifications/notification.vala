// One notification, as received. Nothing of it is written to disk.
namespace Island {
    public class Notification : Object {
        // Pictures sent as pixels are shrunk to this, so a history of them stays small.
        private const int PICTURE_SIZE = 96;
        private const int LARGEST_SENT = 4096;
        private const int LONGEST_MS = 600000;
        // Senders choose how much they send, and all of it is laid out and remembered.
        private const int LONGEST_NAME = 100;
        private const int LONGEST_SUMMARY = 300;
        private const int LONGEST_BODY = 4000;
        private const int MOST_ACTIONS = 8;

        public uint32 id;
        public string app;
        public string app_icon;
        public string summary;
        public string body;
        public string[] actions = {};
        public string category = "";
        public string desktop_entry = "";
        public string urgency = "normal";
        // Milliseconds, or -1 to leave it to the island.
        public int expire_timeout = -1;
        public bool transient = false;
        public bool resident = false;
        public int value = -1;
        public string image_path = "";
        // The name of a picture held in Pictures, if one came as pixels.
        public string picture = "";
        public DateTime time = new DateTime.now_local ();
        public bool closed = false;
        // The timer that will close a transient one.
        public uint expiry = 0;
        // Its row in the list, kept because working it out again for every change adds up.
        public Json.Object? row = null;
        private string? known_image = null;

        public Notification (uint32 id, string app, string app_icon, string summary,
            string body) {
            this.id = id;
            this.app = one_line (app, LONGEST_NAME);
            this.app_icon = app_icon;
            this.summary = cut (summary, LONGEST_SUMMARY);
            this.body = cut (body, LONGEST_BODY);
        }

        // Pairs of a key, which goes back to the sender as it is, and a label.
        public void keep_actions (string[] sent) {
            string[] kept = {};
            for (int i = 0; i + 1 < sent.length && i < 2 * MOST_ACTIONS; i += 2) {
                kept += sent[i];
                kept += one_line (sent[i + 1], LONGEST_NAME);
            }
            actions = kept;
        }

        private static string cut (string text, int longest) {
            // A character takes a byte at least, so a short text needs no counting.
            if (text.length <= longest || text.char_count () <= longest) {
                return text;
            }
            return text.substring (0, text.index_of_nth_char (longest)) + "…";
        }

        private static string one_line (string text, int longest) {
            return cut (text.replace ("\n", " ").replace ("\r", " "), longest);
        }

        // Hints come from any program, so each is used only if it has the right type.
        public void read_hints (HashTable<string, Variant> hints) {
            category = string_hint (hints, "category");
            desktop_entry = string_hint (hints, "desktop-entry");
            image_path = string_hint (hints, "image-path");
            if (image_path == "") {
                image_path = string_hint (hints, "image_path");
            }
            var level = hints.lookup ("urgency");
            if (level != null && level.is_of_type (VariantType.BYTE)) {
                urgency = level.get_byte () == 0 ? "low"
                    : level.get_byte () == 2 ? "critical" : "normal";
            }
            transient = boolean_hint (hints, "transient");
            resident = boolean_hint (hints, "resident");
            var progress = hints.lookup ("value");
            if (progress != null && progress.is_of_type (VariantType.INT32)) {
                value = progress.get_int32 ().clamp (0, 100);
            }
            foreach (unowned string key in new string[] { "image-data", "image_data",
                    "icon_data" }) {
                var data = hints.lookup (key);
                if (picture == "" && data != null) {
                    keep_picture (data);
                }
            }
        }

        public void forget_picture () {
            if (picture != "") {
                Pictures.drop (picture);
                picture = "";
            }
        }

        public bool has_action (string key) {
            // The list is pairs of a key and a label.
            for (int i = 0; i + 1 < actions.length; i += 2) {
                if (actions[i] == key) {
                    return true;
                }
            }
            return false;
        }

        // The data that cards, rules and "history" read.
        public Json.Object describe () {
            var data = new Json.Object ();
            data.set_string_member ("id", id.to_string ());
            data.set_string_member ("app", app);
            data.set_string_member ("desktop-entry", desktop_entry);
            data.set_string_member ("category", category);
            data.set_string_member ("summary", NotificationRules.plain (summary));
            data.set_string_member ("body", NotificationRules.plain (body));
            data.set_string_member ("time", time.format ("%H:%M"));
            // The urgency is the state, so "states" and CSS classes work as for any module.
            data.set_string_member ("state", urgency);
            // So style.css can tell applications apart.
            data.set_string_member ("class", "app-" + css_name (app));
            if (known_image == null) {
                known_image = image_of ();
            }
            if (known_image != "") {
                data.set_string_member ("image", known_image);
            }
            if (value >= 0) {
                data.set_int_member ("value", value);
            }
            if (expire_timeout >= 0) {
                // Senders may ask for days, which only means "stay for long".
                data.set_int_member ("expire", int.min (expire_timeout, LONGEST_MS));
            }
            data.set_array_member ("buttons", buttons ());
            return data;
        }

        // A picture sent with it, or the application's icon, as a path or an icon name.
        private string image_of () {
            if (picture != "") {
                return picture;
            }
            string[] candidates = { image_path, app_icon };
            if (desktop_entry != "") {
                var info = new DesktopAppInfo (desktop_entry + ".desktop");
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
        private Json.Array buttons () {
            var buttons = new Json.Array ();
            for (int i = 0; i + 1 < actions.length; i += 2) {
                if (actions[i] == "default" || actions[i + 1] == "") {
                    continue;
                }
                var button = new Json.Object ();
                button.set_string_member ("title", actions[i + 1]);
                button.set_string_member ("action", "invoke:" + actions[i]);
                buttons.add_object_element (button);
            }
            return buttons;
        }

        private void keep_picture (Variant data) {
            if (!data.is_of_type (new VariantType ("(iiibiiay)"))) {
                return;
            }
            int width = data.get_child_value (0).get_int32 ();
            int height = data.get_child_value (1).get_int32 ();
            int stride = data.get_child_value (2).get_int32 ();
            bool alpha = data.get_child_value (3).get_boolean ();
            int bits = data.get_child_value (4).get_int32 ();
            int channels = data.get_child_value (5).get_int32 ();
            var pixels = data.get_child_value (6);
            if (bits != 8 || channels != (alpha ? 4 : 3) || width < 1 || height < 1
                || width > LARGEST_SENT || height > LARGEST_SENT || stride < width * channels
                || pixels.n_children () < (size_t) stride * (height - 1) + width * channels) {
                return;
            }
            var pixbuf = new Gdk.Pixbuf.from_bytes (pixels.get_data_as_bytes (),
                Gdk.Colorspace.RGB, alpha, 8, width, height, stride);
            picture = Pictures.keep (Pictures.square (pixbuf, PICTURE_SIZE));
        }

        private static string string_hint (HashTable<string, Variant> hints, string key) {
            var hint = hints.lookup (key);
            return hint != null && hint.is_of_type (VariantType.STRING) ? hint.get_string () : "";
        }

        private static bool boolean_hint (HashTable<string, Variant> hints, string key) {
            var hint = hints.lookup (key);
            return hint != null && hint.is_of_type (VariantType.BOOLEAN) && hint.get_boolean ();
        }

        private static string css_name (string app) {
            var name = new StringBuilder ();
            foreach (var letter in app.down ().to_utf8 ()) {
                name.append_c (letter.isalnum () ? letter : '-');
            }
            return name.str;
        }
    }
}
