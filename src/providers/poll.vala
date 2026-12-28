// A source with no event to wait for, read every few seconds while something watches it.
namespace Island {
    public abstract class PollProvider : Provider {
        private int interval;
        private int watchers = 0;
        private uint timer = 0;

        protected PollProvider (int interval) {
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
            read ();
            if (timer == 0) {
                // Whole seconds let the system wake once for several timers.
                timer = Timeout.add_seconds (interval, on_tick);
            }
        }

        public override void stop () {
            if (timer != 0) {
                Source.remove (timer);
                timer = 0;
            }
        }

        protected abstract void read ();

        private bool on_tick () {
            read ();
            return Source.CONTINUE;
        }

        // A percentage or temperature with its level, in the shape a command would print it.
        protected static Json.Object reading (int value, Level level) {
            var state = level.of (value);
            var object = new Json.Object ();
            object.set_string_member ("text", value.to_string ());
            object.set_int_member ("value", value);
            object.set_string_member ("state", state);
            if (state != Level.NORMAL) {
                object.set_boolean_member ("alert", true);
            }
            return object;
        }

        protected void publish_missing () {
            var object = new Json.Object ();
            object.set_boolean_member ("visible", false);
            publish (object);
        }

        protected static string contents_of (string path) {
            string content;
            try {
                FileUtils.get_contents (path, out content);
            } catch (FileError error) {
                return "";
            }
            return content;
        }
    }
}
