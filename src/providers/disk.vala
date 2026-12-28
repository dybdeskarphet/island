// How full a filesystem is.
namespace Island {
    public class DiskProvider : PollProvider {
        private Level level;
        private File folder;

        public DiskProvider (int interval, Level level, string path) {
            base (interval);
            this.level = level;
            folder = File.new_for_path (path);
        }

        protected override void read () {
            ask.begin ();
        }

        // Asynchronous, because a network filesystem can take arbitrarily long to answer.
        private async void ask () {
            try {
                var info = yield folder.query_filesystem_info_async (
                    FileAttribute.FILESYSTEM_SIZE + "," + FileAttribute.FILESYSTEM_USED + ","
                        + FileAttribute.FILESYSTEM_FREE);
                uint64 size = info.get_attribute_uint64 (FileAttribute.FILESYSTEM_SIZE);
                uint64 used = info.get_attribute_uint64 (FileAttribute.FILESYSTEM_USED);
                uint64 free = info.get_attribute_uint64 (FileAttribute.FILESYSTEM_FREE);
                if (size == 0 || used + free == 0) {
                    publish_missing ();
                    return;
                }
                // Like df: what is reserved for root counts neither as used nor as free.
                var object = reading ((int) Math.round ((double) used / (used + free) * 100),
                    level);
                object.set_string_member ("used", format_size (used));
                object.set_string_member ("free", format_size (free));
                object.set_string_member ("total", format_size (size));
                publish (object);
            } catch (Error error) {
                warning ("disk: %s", error.message);
                publish_missing ();
            }
        }
    }
}
