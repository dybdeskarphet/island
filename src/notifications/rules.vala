// How one notification should look and behave, worked out from the settings.
namespace Island {
    public class NotificationRules : Object {
        private const int DEFAULT_MS = 5000;

        // "data" describes the notification, with its urgency as "state". A rule applies when
        // everything under its "match" is equal, ignoring case, and later rules win.
        public static Settings options_for (Settings options, Settings data) {
            var result = new Json.Object ();
            result.set_int_member ("duration-ms",
                (int) options.number ("duration-ms", DEFAULT_MS, 0, 600000));
            if (data.text ("state") == "critical") {
                result.set_int_member ("duration-ms",
                    (int) options.number ("critical-duration-ms", 0, 0, 600000));
            }
            var chosen = options.overridden_by (new Settings (result));
            foreach (unowned Settings rule in options.objects ("rules")) {
                if (matches (rule.child ("match"), data)) {
                    chosen = chosen.overridden_by (rule);
                }
            }
            return chosen;
        }

        // Applications may send markup and line breaks. A card shows one flowing piece of text.
        public static string plain (string body) {
            try {
                var tags = new Regex ("<[^<>]*>");
                var space = new Regex ("\\s+");
                var text = tags.replace (body, -1, 0, "");
                text = text.replace ("&lt;", "<").replace ("&gt;", ">").replace ("&quot;", "\"")
                    .replace ("&apos;", "'").replace ("&amp;", "&");
                return space.replace (text, -1, 0, " ").strip ();
            } catch (RegexError error) {
                return body;
            }
        }

        private static bool matches (Settings? match, Settings data) {
            if (match == null) {
                return false;
            }
            foreach (unowned string key in match.keys ()) {
                if (match.printable (key).down () != data.printable (key).down ()) {
                    return false;
                }
            }
            return true;
        }
    }
}
