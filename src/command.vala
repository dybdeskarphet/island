// A user's command, run once for all islands, and only while someone watches it.
namespace Island {
    public class Command : Object {
        public signal void updated ();

        public Output? output { get; private set; }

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

        public void watch () {
            if (watchers++ == 0) {
                refresh ();
            }
        }

        public void unwatch () {
            if (--watchers == 0) {
                stop ();
            }
        }

        public void refresh () {
            if (watchers == 0) {
                return;
            }
            stop ();
            running = new Cancellable ();
            run.begin (running);
        }

        public void stop () {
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
                if (id != null) {
                    launcher.setenv ("ISLAND_ID", id, true);
                }
                var action = launcher.spawnv ({ "/bin/sh", "-c", line });
                yield action.wait_async ();
            } catch (Error error) {
                warning ("%s: %s", line, error.message);
            }
        }

        private async void run (Cancellable cancellable) {
            try {
                var launcher = new SubprocessLauncher (SubprocessFlags.STDOUT_PIPE);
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
                    run.begin (cancellable);
                    return Source.REMOVE;
                });
            }
        }
    }
}
