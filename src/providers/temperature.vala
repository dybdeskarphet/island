// The processor's temperature in degrees Celsius.
namespace Island {
    public class TemperatureProvider : PollProvider {
        private const string SENSORS = "/sys/class/hwmon";
        private const string FALLBACK = "/sys/class/thermal/thermal_zone0/temp";
        // The names processor sensors go by.
        private const string[] PROCESSORS = { "k10temp", "coretemp", "zenpower", "cpu_thermal" };

        private Level level;
        private string path;

        // "sensor" is a file, or the name a sensor gives itself. Empty finds the processor's.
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

        private static string find (string wanted) {
            string[] names = wanted != "" ? new string[] { wanted } : PROCESSORS;
            foreach (unowned string name in names) {
                try {
                    var directory = Dir.open (SENSORS);
                    unowned string? entry;
                    while ((entry = directory.read_name ()) != null) {
                        var folder = Path.build_filename (SENSORS, entry);
                        if (contents_of (Path.build_filename (folder, "name")).strip () == name) {
                            return Path.build_filename (folder, "temp1_input");
                        }
                    }
                } catch (FileError error) {
                    debug ("%s", error.message);
                }
            }
            return wanted == "" ? FALLBACK : "";
        }
    }
}
