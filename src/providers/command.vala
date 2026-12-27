// A user's command, run once for all islands, and only while someone watches it.
namespace Island {
    public class Command : Provider {
        // Names the environment variables the island set for itself.
        public const string OWN_SETTINGS = "ISLAND_OWN_SETTINGS";

        private string line;
        // Seconds between runs. Zero runs once, or keeps reading a command that doesn't exit.
        private int interval;
        private int watchers = 0;
        private uint timer = 0;
        private Subprocess? process = null;
        private Cancellable? running = null;

        public Command (string line, int interval) {
            this.line = line;
            this.interval = interval;
        }

        public override void watch () {
            if (watchers++ == 0) {
                refresh ();
            }
        }

        public override void unwatch () {
            if (--watchers == 0) {
                stop ();
            }
        }

        public override void refresh () {
            if (watchers == 0) {
                return;
            }
            stop ();
            running = new Cancellable ();
            read_lines.begin (running);
        }

        public override void stop () {
            if (timer != 0) {
                Source.remove (timer);
                timer = 0;
            }
            if (running != null) {
                running.cancel ();
                running = null;
            }
            // The whole group, so that nothing a shell script started is left behind.
            var id = process != null ? process.get_identifier () : null;
            if (id != null) {
                Posix.kill (-int.parse (id), Posix.Signal.TERM);
            }
            process = null;
        }

        // Runs something the user clicked. Returns when it has finished.
        // A list row's id arrives as $ISLAND_ID.
        public static async void act (string line, string? id = null) {
            try {
                var launcher = new SubprocessLauncher (SubprocessFlags.NONE);
                leave_own_settings_behind (launcher);
                if (id != null) {
                    launcher.setenv ("ISLAND_ID", id, true);
                }
                var action = launcher.spawnv ({ "/bin/sh", "-c", line });
                yield action.wait_async ();
            } catch (Error error) {
                warning ("%s: %s", line, error.message);
            }
        }

        // What the island set to tune itself must not reach the programs it starts.
        private static void leave_own_settings_behind (SubprocessLauncher launcher) {
            foreach (unowned string name in Environment.get_variable (OWN_SETTINGS) != null
                ? Environment.get_variable (OWN_SETTINGS).split (" ") : new string[0]) {
                launcher.unsetenv (name);
            }
            launcher.unsetenv (OWN_SETTINGS);
        }

        private async void read_lines (Cancellable cancellable) {
            try {
                var launcher = new SubprocessLauncher (SubprocessFlags.STDOUT_PIPE);
                leave_own_settings_behind (launcher);
                launcher.set_child_setup (() => Posix.setsid ());
                process = launcher.spawnv ({ "/bin/sh", "-c", line });

                var reader = new DataInputStream (process.get_stdout_pipe ());
                string? text;
                while ((text = yield reader.read_line_utf8_async (
                        Priority.DEFAULT, cancellable)) != null) {
                    output = Output.parse (text);
                    updated ();
                }
                yield process.wait_async (cancellable);
                if (!process.get_successful ()) {
                    warning ("command failed: %s", line);
                }
                process = null;
            } catch (Error error) {
                if (cancellable.is_cancelled ()) {
                    return;
                }
                warning ("%s: %s", line, error.message);
            }

            if (interval > 0 && !cancellable.is_cancelled ()) {
                timer = Timeout.add_seconds (interval, () => {
                    timer = 0;
                    read_lines.begin (cancellable);
                    return Source.REMOVE;
                });
            }
        }
    }
}
