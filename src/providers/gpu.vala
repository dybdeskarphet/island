// How busy the graphics card is, where its driver says: amdgpu does.
namespace Island {
    public class GpuProvider : PollProvider {
        private const string CARDS = "/sys/class/drm";
        private const string BUSY = "device/gpu_busy_percent";

        private Level level;
        private string path;

        // "path" is a file holding a percentage. Empty finds a card that has one.
        public GpuProvider (int interval, Level level, string path) {
            base (interval);
            this.level = level;
            this.path = path != "" ? path : find ();
        }

        protected override void read () {
            var content = contents_of (path).strip ();
            double busy = 0;
            if (content == "" || !double.try_parse (content, out busy)) {
                publish_missing ();
                return;
            }
            var state = reading ((int) Math.round (busy), level);
            state.set_array_member ("items", details ((int) Math.round (busy)));
            publish (state);
        }

        // Rows for the card's page: what amdgpu says beside the percentage.
        private Json.Array details (int busy) {
            var items = new Json.Array ();
            detail (items, "busy").set_int_member ("value", busy);

            var card = Path.get_dirname (path);
            double used = number_in (card, "mem_info_vram_used");
            double total = number_in (card, "mem_info_vram_total");
            if (total > 0) {
                var item = detail (items, "vram");
                item.set_int_member ("value", (int) Math.round (used / total * 100));
                item.set_string_member ("used",
                    format_size ((uint64) used, FormatSizeFlags.IEC_UNITS));
                item.set_string_member ("total",
                    format_size ((uint64) total, FormatSizeFlags.IEC_UNITS));
            }

            var sensors = first_in (Path.build_filename (card, "hwmon"));
            double degrees = number_in (sensors, "temp1_input") / 1000;
            if (degrees > 0) {
                detail (items, "temperature").set_int_member ("value", (int) Math.round (degrees));
            }
            double watts = double.max (number_in (sensors, "power1_average"),
                number_in (sensors, "power1_input")) / 1000000;
            if (watts > 0) {
                detail (items, "power").set_string_member ("watts", "%.1f".printf (watts));
            }
            double hertz = number_in (sensors, "freq1_input");
            if (hertz > 0) {
                detail (items, "clock").set_int_member ("mhz", (int) Math.round (hertz / 1000000));
            }
            return items;
        }

        private static string first_in (string folder) {
            try {
                var name = Dir.open (folder).read_name ();
                return name != null ? Path.build_filename (folder, name) : folder;
            } catch (FileError error) {
                return folder;
            }
        }

        private static string find () {
            try {
                var directory = Dir.open (CARDS);
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    var file = Path.build_filename (CARDS, entry, BUSY);
                    if (FileUtils.test (file, FileTest.EXISTS)) {
                        return file;
                    }
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            return "";
        }
    }
}
