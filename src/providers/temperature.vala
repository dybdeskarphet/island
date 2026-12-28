// One sensor's temperature in degrees Celsius.
namespace Island {
    public class TemperatureProvider : PollProvider {
        private const string SENSORS = "/sys/class/hwmon";

        private Level level;
        private string path;

        // "sensor" is the name a driver gives itself, such as "k10temp", or a file in
        // thousandths of a degree.
        public TemperatureProvider (int interval, Level level, string sensor) {
            base (interval);
            this.level = level;
            path = sensor.has_prefix ("/") ? sensor : find (sensor);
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

        // Empty if no driver goes by that name, after saying which names there are.
        private static string find (string wanted) {
            var names = new StringBuilder ();
            try {
                var directory = Dir.open (SENSORS);
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    var folder = Path.build_filename (SENSORS, entry);
                    var first = Path.build_filename (folder, "temp1_input");
                    if (!FileUtils.test (first, FileTest.EXISTS)) {
                        continue;
                    }
                    var name = contents_of (Path.build_filename (folder, "name")).strip ();
                    if (name == wanted) {
                        return first;
                    }
                    names.append (names.len > 0 ? ", " : "").append (name);
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            warning ("config: \"temperature\" needs a \"sensor\" from: %s", names.str);
            return "";
        }
    }
}
