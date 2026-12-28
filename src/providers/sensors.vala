// Every temperature the kernel knows, as rows of a list.
namespace Island {
    public class SensorsProvider : PollProvider {
        private const string SENSORS = "/sys/class/hwmon";
        // A chip reports at most a handful.
        private const int PER_CHIP = 8;

        public SensorsProvider (int interval) {
            base (interval);
        }

        protected override void read () {
            var chips = new List<string> ();
            try {
                var directory = Dir.open (SENSORS);
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    chips.insert_sorted (entry, strcmp);
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            var items = new Json.Array ();
            foreach (unowned string entry in chips) {
                var folder = Path.build_filename (SENSORS, entry);
                var chip = contents_of (Path.build_filename (folder, "name")).strip ();
                for (int i = 1; i <= PER_CHIP; i++) {
                    var base_name = Path.build_filename (folder, "temp%d".printf (i));
                    var value = contents_of (base_name + "_input").strip ();
                    if (value == "") {
                        continue;
                    }
                    int degrees = (int) Math.round (double.parse (value) / 1000);
                    var item = new Json.Object ();
                    item.set_string_member ("id", entry + ":" + i.to_string ());
                    item.set_string_member ("kind", chip);
                    item.set_string_member ("title", chip);
                    item.set_string_member ("subtitle",
                        contents_of (base_name + "_label").strip ());
                    item.set_int_member ("value", degrees);
                    item.set_string_member ("section", "sensors");
                    items.add_object_element (item);
                }
            }
            var state = new Json.Object ();
            state.set_array_member ("items", items);
            publish (state);
        }
    }
}
