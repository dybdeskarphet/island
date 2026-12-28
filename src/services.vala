// What all islands share: the config, niri, the user's commands and the current alerts.
namespace Island {
    public class Services : Object {
        // Settings a built-in source is made from.
        private const string[] OPTIONS = {
            "interval", "warning", "critical", "path", "sensor", "sort", "rows", "show-passive"
        };

        public Config config { get; private set; }
        public Niri niri { get; private set; }
        public Alerts alerts { get; private set; default = new Alerts (); }
        private Inbox inbox;
        private Tray tray;

        // Commands by module name, and the built-in sources by their own.
        private HashTable<string, Provider> sources =
            new HashTable<string, Provider> (str_hash, str_equal);
        private Popups? popups = null;
        // The alerting commands and their connections, which stop () has to remove.
        private Provider[] alerting = {};
        private ulong[] handlers = {};

        public Services (Config config, Niri niri, Inbox inbox, Tray tray) {
            this.inbox = inbox;
            this.tray = tray;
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
            // As do modules that look at another disk or sensor, or alert at other levels.
            foreach (unowned string option in OPTIONS) {
                if (settings.has (option)) {
                    id += " %s=%s".printf (option, settings.printable (option));
                }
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

        // For the command line. Moves a module's value: "50", "+5" or "-5". Returns what was
        // wrong, or null.
        public string? set_value (string name, string amount) {
            var settings = config.modules.lookup (name);
            var found = built_in_source (name, settings);
            if (found == null) {
                return "\"%s\" is not a module with a \"source\"".printf (name);
            }
            var output = found.output;
            if (output == null || !output.has_value) {
                return "\"%s\" has no value to set".printf (name);
            }
            double min = settings.number ("min", 0, -1000000, 1000000);
            double max = double.max (min, settings.number ("max", 100, -1000000, 1000000));
            bool relative = amount.has_prefix ("+") || amount.has_prefix ("-");
            double wanted = (relative ? output.value : 0) + double.parse (amount);
            // A value already past a limit, as a boosted volume, is never pulled back by a step
            // that points away from it.
            wanted = relative ? wanted.clamp (double.min (min, output.value),
                double.max (max, output.value)) : wanted.clamp (min, max);
            if (wanted != output.value) {
                found.set_value (wanted);
            } else if (popups != null) {
                popups.repeat (name);
            }
            return null;
        }

        // For the command line. Does what a click on the module's tile or button would.
        public string? run (string name, string action) {
            var found = built_in_source (name, config.modules.lookup (name));
            if (found == null) {
                return "\"%s\" is not a module with a \"source\"".printf (name);
            }
            found.run (action);
            return null;
        }

        private Provider? built_in_source (string name, Settings? settings) {
            return settings != null && settings.text ("source") != ""
                ? source (name, settings) : null;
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
                case "tray":
                    return new TrayProvider (tray, settings.boolean ("show-passive", false));
                case "tray-menu":
                    return new TrayMenuProvider (tray);
                case "mic-use":
                    return new MicUseProvider ();
                case "screen-share":
                    return new ScreenShareProvider (niri);
                case "brightness":
                    return new BrightnessProvider (config.backlight);
                case "media":
                    return new MediaProvider (new PlayerFilter (
                        settings.strings ("allow", {}), settings.strings ("deny", {})));
                case "notifications":
                    return new NotificationsProvider (inbox);
                case "dnd":
                    return new DndProvider (inbox);
                case "cpu":
                    return new CpuProvider (seconds (settings, 3), level (settings, 80, 95));
                case "processes":
                    return new ProcessesProvider (seconds (settings, 3),
                        settings.text ("sort", "cpu"), (int) settings.number ("rows", 8, 1, 50));
                case "sensors":
                    return new SensorsProvider (seconds (settings, 5));
                case "mounts":
                    return new MountsProvider (seconds (settings, 60));
                case "bluetooth":
                    return new BluetoothProvider ();
                case "wifi":
                    return new WifiProvider ();
                case "gpu":
                    return new GpuProvider (seconds (settings, 3), level (settings, 90, 98),
                        settings.text ("path"));
                case "memory":
                    return new MemoryProvider (seconds (settings, 5), level (settings, 80, 92));
                case "temperature":
                    // Its alert has it read all the time, the only such reading by default.
                    return new TemperatureProvider (seconds (settings, 10),
                        level (settings, 85, 95), settings.text ("sensor"));
                case "disk":
                    return new DiskProvider (seconds (settings, 60), level (settings, 85, 95),
                        settings.text ("path", "/"));
                case "battery":
                    return new BatteryProvider (new Level (
                        settings.number ("warning", 30, 0, 100),
                        settings.number ("critical", 15, 0, 100), true));
                default:
                    warning ("config: unknown source \"%s\"", name);
                    return null;
            }
        }

        private static int seconds (Settings settings, int fallback) {
            return (int) settings.number ("interval", fallback, 1, 86400);
        }

        private static Level level (Settings settings, double warning_at, double critical_at) {
            return new Level (settings.number ("warning", warning_at, 0, 1000),
                settings.number ("critical", critical_at, 0, 1000));
        }

        // Modules that may alert have to run even when no island shows them.
        public void start_alerting () {
            config.modules.foreach ((name, settings) => {
                if (!settings.has ("alert")
                    || (!settings.has ("exec") && !settings.has ("source"))) {
                    return;
                }
                var options = settings.child_if_object ("alert");
                if (options == null && !settings.boolean ("alert", false)) {
                    return;
                }
                var found = source (name, settings);
                if (found == null) {
                    return;
                }
                var rule = options != null ? AlertRule.read (options) : null;
                handlers += found.updated.connect (() => alerts.update (name, settings,
                    options, rule != null ? rule.judge (found.output) : found.output));
                alerting += found;
                // A source an island made already will not say again what it has said.
                if (found.output != null) {
                    alerts.update (name, settings, options,
                        rule != null ? rule.judge (found.output) : found.output);
                }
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
                // Or a command that finishes late would start the old source again.
                alerting[i].unwatch ();
            }
            alerting = {};
            handlers = {};
            sources.foreach ((key, source) => source.stop ());
        }
    }
}
