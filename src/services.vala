// What all islands share: the config, niri, the user's commands and the current alerts.
namespace Island {
    public class Services : Object {
        public Config config { get; private set; }
        public Niri niri { get; private set; }
        public Alerts alerts { get; private set; default = new Alerts (); }
        private Inbox inbox;

        // Commands by module name, and the built-in sources by their own.
        private HashTable<string, Provider> sources =
            new HashTable<string, Provider> (str_hash, str_equal);
        private Popups? popups = null;
        // The alerting commands and their connections, which stop () has to remove.
        private Provider[] alerting = {};
        private ulong[] handlers = {};

        public Services (Config config, Niri niri, Inbox inbox) {
            this.inbox = inbox;
            this.config = config;
            this.niri = niri;
        }

        // Where a module's data comes from: a built-in "source", or else its "exec".
        public Provider? source (string key, Settings settings) {
            var builtin = settings.text ("source");
            if (builtin == "" && !settings.has ("exec")) {
                return null;
            }
            // No module name has a space, so the two kinds can't collide.
            var id = builtin != "" ? "source " + builtin : key;
            if (builtin == "media") {
                // Modules that filter players differently need their own.
                id += " %s / %s".printf (string.joinv (",", settings.strings ("allow", {})),
                    string.joinv (",", settings.strings ("deny", {})));
            }
            var found = sources.lookup (id);
            if (found == null) {
                found = builtin != "" ? create_builtin (builtin, settings) : new Command (
                    settings.text ("exec"), (int) settings.number ("interval", 0, 0, 86400));
                if (found != null) {
                    sources.insert (id, found);
                }
            }
            return found;
        }

        // The history, which popups act on too.
        public Provider? notifications () {
            var settings = new Json.Object ();
            settings.set_string_member ("source", "notifications");
            return source ("notifications", new Settings (settings));
        }

        public void start_popups () {
            popups = new Popups (this);
        }

        private Provider? create_builtin (string name, Settings settings) {
            switch (name) {
                case "volume":
                    return new VolumeProvider (false);
                case "microphone":
                    return new VolumeProvider (true);
                case "outputs":
                    return new OutputsProvider ();
                case "brightness":
                    return new BrightnessProvider (config.backlight);
                case "media":
                    return new MediaProvider (new PlayerFilter (
                        settings.strings ("allow", {}), settings.strings ("deny", {})));
                case "notifications":
                    return new NotificationsProvider (inbox);
                case "dnd":
                    return new DndProvider (inbox);
                default:
                    warning ("config: unknown source \"%s\"", name);
                    return null;
            }
        }

        // Modules that may alert have to run even when no island shows them.
        public void start_alerting () {
            config.modules.foreach ((name, settings) => {
                if (!settings.has ("alert") || !settings.has ("exec")) {
                    return;
                }
                var options = settings.child_if_object ("alert");
                if (options == null && !settings.boolean ("alert", false)) {
                    return;
                }
                var found = source (name, settings);
                handlers += found.updated.connect (
                    () => alerts.update (name, settings, options, found.output));
                alerting += found;
                found.watch ();
            });
        }

        public void stop () {
            if (popups != null) {
                popups.stop ();
                popups = null;
            }
            for (int i = 0; i < alerting.length; i++) {
                alerting[i].disconnect (handlers[i]);
            }
            alerting = {};
            handlers = {};
            sources.foreach ((key, source) => source.stop ());
        }
    }
}
