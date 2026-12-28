// How one notification should look and behave, worked out from the settings.
namespace Island {
    public class NotificationRules : Object {
        private const int DEFAULT_MS = 5000;

        // "data" describes the notification, with its urgency as "state". A rule applies when
        // everything under its "match" is equal, ignoring case, and later rules win.
        public static Settings options_for (Settings options, Settings data) {
            var result = new Json.Object ();
            // The sender may ask for a time, where zero means until dismissed.
            var duration = data.has ("expire")
                ? data.number ("expire", DEFAULT_MS, 0, 600000)
                : options.number ("duration-ms", DEFAULT_MS, 0, 600000);
            result.set_int_member ("duration-ms", (int) duration);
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
            var text = new StringBuilder ();
            foreach (unowned string part in parts_of (body)) {
                if (!is_tag (part)) {
                    text.append (unescape (part));
                }
            }
            return flow (text.str);
        }

        // The same, keeping bold, italics and underlines, as markup that is safe to show.
        public static string markup (string body) {
            var text = new StringBuilder ();
            var open = new StringBuilder ();
            foreach (unowned string part in parts_of (body)) {
                if (!is_tag (part)) {
                    text.append (Markup.escape_text (unescape (part)));
                    continue;
                }
                var tag = part.down ();
                if (tag == "<b>" || tag == "<i>" || tag == "<u>") {
                    text.append (tag);
                    open.append_c (tag[1]);
                } else if (tag == "</b>" || tag == "</i>" || tag == "</u>") {
                    // Tags that don't nest properly would make the whole line unreadable.
                    if (open.len == 0 || open.str[open.len - 1] != tag[2]) {
                        return Markup.escape_text (plain (body));
                    }
                    open.truncate (open.len - 1);
                    text.append (tag);
                }
            }
            return open.len == 0 ? flow (text.str) : Markup.escape_text (plain (body));
        }

        // Text and tags, in order.
        private static string[] parts_of (string body) {
            try {
                return new Regex ("(<[^<>]*>)").split (body);
            } catch (RegexError error) {
                return { body };
            }
        }

        private static bool is_tag (string part) {
            return part.has_prefix ("<") && part.has_suffix (">");
        }

        private static string unescape (string text) {
            return text.replace ("&lt;", "<").replace ("&gt;", ">").replace ("&quot;", "\"")
                .replace ("&apos;", "'").replace ("&amp;", "&");
        }

        private static string flow (string text) {
            try {
                // Control characters too: history goes to a terminal, which would obey them.
                return new Regex ("[\\s\\p{Cc}]+").replace (text, -1, 0, " ").strip ();
            } catch (RegexError error) {
                return text;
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
