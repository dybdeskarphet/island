// One sensor's temperature in degrees Celsius.
namespace Island {
    public class TemperatureProvider : PollProvider {
        private const string SENSORS = "/sys/class/hwmon";
        // The drivers that report a processor's own temperature.
        private const string[] PROCESSOR = { "k10temp", "coretemp", "zenpower", "cpu_thermal" };

        private Level level;
        private string path;

        // "sensor" is the name a driver gives itself, such as "k10temp", or a file in
        // thousandths of a degree. Empty takes the processor's.
        public TemperatureProvider (int interval, Level level, string sensor) {
            base (interval);
            this.level = level;
            if (sensor.has_prefix ("/")) {
                path = sensor;
                return;
            }
            string names;
            path = find (SENSORS, sensor, out names);
            if (path != "") {
                return;
            }
            if (sensor != "") {
                warning ("config: there is no sensor \"%s\"; \"temperature\" can use: %s", sensor,
                    names);
            } else if (names != "") {
                message ("no processor sensor known; give \"temperature\" a \"sensor\" from: %s",
                    names);
            }
        }

        public override void refresh () {
            // With nothing to read, there is no reason to wake.
            if (path == "") {
                publish_missing ();
                return;
            }
            base.refresh ();
        }

        protected override void read () {
            var content = contents_of (path).strip ();
            double thousandths = 0;
            if (content == "" || !double.try_parse (content, out thousandths)) {
                publish_missing ();
                return;
            }
            publish (reading ((int) Math.round (thousandths / 1000), level));
        }

        // The file to read in a folder laid out as /sys/class/hwmon, or empty. "names" gets
        // the drivers that could have been asked for.
        public static string find (string sensors, string wanted, out string names) {
            var files = new HashTable<string, string> (str_hash, str_equal);
            var found = new StringBuilder ();
            try {
                var directory = Dir.open (sensors);
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    var folder = Path.build_filename (sensors, entry);
                    var first = Path.build_filename (folder, "temp1_input");
                    if (!FileUtils.test (first, FileTest.EXISTS)) {
                        continue;
                    }
                    var name = contents_of (Path.build_filename (folder, "name")).strip ();
                    files.insert (name, first);
                    found.append (found.len > 0 ? ", " : "").append (name);
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            names = found.str;
            if (wanted != "") {
                return files.lookup (wanted) ?? "";
            }
            foreach (unowned string name in PROCESSOR) {
                if (name in files) {
                    return files.lookup (name);
                }
            }
            return "";
        }
    }
}
