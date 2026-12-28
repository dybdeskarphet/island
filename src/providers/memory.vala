// How much of the memory is in use.
namespace Island {
    public class MemoryProvider : PollProvider {
        private const double KB_PER_GIB = 1024 * 1024;

        private Level level;

        public MemoryProvider (int interval, Level level) {
            base (interval);
            this.level = level;
        }

        // /proc/meminfo, in kB. "Available" is what could be had without swapping.
        public static bool parse (string content, out uint64 total, out uint64 available) {
            total = 0;
            available = 0;
            foreach (unowned string line in content.split ("\n")) {
                if (line.has_prefix ("MemTotal:")) {
                    total = uint64.parse (line.substring (9).strip ());
                } else if (line.has_prefix ("MemAvailable:")) {
                    available = uint64.parse (line.substring (13).strip ());
                }
            }
            return total > 0 && available <= total;
        }

        protected override void read () {
            uint64 total, available;
            if (!parse (contents_of ("/proc/meminfo"), out total, out available)) {
                publish_missing ();
                return;
            }
            uint64 used = total - available;
            var object = reading ((int) Math.round ((double) used / total * 100), level);
            object.set_string_member ("used", "%.1f GiB".printf (used / KB_PER_GIB));
            object.set_string_member ("free", "%.1f GiB".printf (available / KB_PER_GIB));
            object.set_string_member ("total", "%.1f GiB".printf (total / KB_PER_GIB));
            publish (object);
        }
    }
}
