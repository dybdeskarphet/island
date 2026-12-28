// The ready-made modules of data/presets.json, which the user's config can change.
namespace Island {
    public class Presets {
        // The user's keys are laid over the preset's, however deep. But a module with its own
        // "exec" or "source" is a new one, and drops a preset that reads something else. A preset
        // that reads nothing, as the calendar's, is only words and looks.
        public static void apply (HashTable<string, Settings> modules, string json) {
            var parser = new Json.Parser ();
            try {
                parser.load_from_data (json);
            } catch (Error error) {
                critical ("presets: %s", error.message);
                return;
            }
            var presets = new Settings (parser.get_root ().get_object ());
            foreach (unowned string name in presets.keys ()) {
                var user = modules.lookup (name);
                var preset = presets.child (name);
                if (user == null) {
                    modules.insert (name, preset);
                } else if ((!preset.has ("source") && !preset.has ("exec"))
                    || (!user.has ("exec") && !user.has ("source"))) {
                    modules.insert (name, preset.extended_by (user));
                }
            }
        }
    }
}
