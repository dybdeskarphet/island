// How busy the processor was since the last reading.
namespace Island {
    public class CpuProvider : PollProvider {
        // The first figure needs two readings a moment apart.
        private const int FIRST_MS = 500;

        private Level level;
        private uint64 total = 0;
        private uint64 idle = 0;
        private uint first = 0;

        public CpuProvider (int interval, Level level) {
            base (interval);
            this.level = level;
        }

        public override void stop () {
            base.stop ();
            if (first != 0) {
                Source.remove (first);
                first = 0;
            }
            total = 0;
        }

        // The first line of /proc/stat: time spent in each way since the machine started.
        public static bool parse (string content, out uint64 total, out uint64 idle) {
            total = 0;
            idle = 0;
            if (!content.has_prefix ("cpu ")) {
                return false;
            }
            var line = content.split ("\n", 2)[0];
            var fields = line.substring (4).strip ().split (" ");
            if (fields.length < 5) {
                return false;
            }
            // Past the eighth are times already counted in the first ones.
            for (int i = 0; i < int.min (fields.length, 8); i++) {
                total += uint64.parse (fields[i]);
            }
            idle = uint64.parse (fields[3]) + uint64.parse (fields[4]);
            return true;
        }

        protected override void read () {
            uint64 now, now_idle;
            if (!parse (contents_of ("/proc/stat"), out now, out now_idle)) {
                publish_missing ();
                return;
            }
            if (total == 0) {
                first = Timeout.add (FIRST_MS, on_first);
            } else if (now > total) {
                double busy = 1.0 - (double) (now_idle - idle) / (double) (now - total);
                publish (reading ((int) Math.round (busy.clamp (0, 1) * 100), level));
            }
            total = now;
            idle = now_idle;
        }

        private bool on_first () {
            first = 0;
            read ();
            return Source.REMOVE;
        }
    }
}
