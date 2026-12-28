// How full each disk's filesystem is, as rows of a list.
namespace Island {
    public class MountsProvider : PollProvider {
        public MountsProvider (int interval) {
            base (interval);
        }

        // Where the filesystems on real devices are mounted, one place for each device.
        public static string[] parse (string mounts) {
            string[] folders = {};
            var seen = new GenericSet<string> (str_hash, str_equal);
            foreach (unowned string line in mounts.split ("\n")) {
                var fields = line.split (" ");
                if (fields.length < 3 || !fields[0].has_prefix ("/dev/")
                    || fields[0].has_prefix ("/dev/loop") || seen.contains (fields[0])) {
                    continue;
                }
                seen.add (fields[0]);
                // Spaces and such are written as \040.
                folders += fields[1].compress ();
            }
            return folders;
        }

        protected override void read () {
            ask.begin ();
        }

        private async void ask () {
            var items = new Json.Array ();
            foreach (unowned string folder in parse (contents_of ("/proc/self/mounts"))) {
                try {
                    var info = yield File.new_for_path (folder).query_filesystem_info_async (
                        "filesystem::*");
                    uint64 used = info.get_attribute_uint64 (FileAttribute.FILESYSTEM_USED);
                    uint64 free = info.get_attribute_uint64 (FileAttribute.FILESYSTEM_FREE);
                    if (used + free == 0) {
                        continue;
                    }
                    var item = new Json.Object ();
                    item.set_string_member ("id", folder);
                    item.set_string_member ("title", folder);
                    item.set_int_member ("value",
                        (int) Math.round ((double) used / (used + free) * 100));
                    item.set_string_member ("used", format_size (used));
                    item.set_string_member ("free", format_size (free));
                    item.set_string_member ("total", format_size (
                        info.get_attribute_uint64 (FileAttribute.FILESYSTEM_SIZE)));
                    item.set_string_member ("section", "disks");
                    items.add_object_element (item);
                } catch (Error error) {
                    debug ("%s: %s", folder, error.message);
                }
            }
            var state = new Json.Object ();
            state.set_array_member ("items", items);
            publish (state);
        }
    }
}
