// What all islands share: the config, niri, the user's commands and the current alerts.
namespace Island {
    public class Services : Object {
        public Config config { get; private set; }
        public Niri niri { get; private set; }
        public Alerts alerts { get; private set; default = new Alerts (); }

        private HashTable<string, Command> commands =
            new HashTable<string, Command> (str_hash, str_equal);
        // The alerting commands and their connections, which stop () has to remove.
        private Command[] alerting = {};
        private ulong[] handlers = {};

        public Services (Config config, Niri niri) {
            this.config = config;
            this.niri = niri;
        }

        public Command command (string key, Settings settings) {
            var found = commands.lookup (key);
            if (found == null) {
                found = new Command (
                    settings.text ("exec"), (int) settings.number ("interval", 0, 0, 86400));
                commands.insert (key, found);
            }
            return found;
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
                var source = command (name, settings);
                handlers += source.updated.connect (
                    () => alerts.update (name, options, source.output));
                alerting += source;
                source.watch ();
            });
        }

        public void stop () {
            for (int i = 0; i < alerting.length; i++) {
                alerting[i].disconnect (handlers[i]);
            }
            alerting = {};
            handlers = {};
            commands.foreach ((key, command) => command.stop ());
        }
    }
}
