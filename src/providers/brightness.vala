// The laptop screen's backlight.
namespace Island {
    public class BrightnessProvider : Provider {
        private const string DEVICES = "/sys/class/backlight";

        private string directory;
        private double maximum = 0;
        private FileMonitor? monitor = null;

        // "device" is a name under /sys/class/backlight or a folder. Empty finds one.
        public BrightnessProvider (string device) {
            var name = device != "" ? device : first_device ();
            directory = name.has_prefix ("/") ? name : Path.build_filename (DEVICES, name);
            maximum = number_in ("max_brightness");
            if (name == "" || maximum <= 0) {
                var hidden = new Json.Object ();
                hidden.set_boolean_member ("visible", false);
                publish (hidden);
                return;
            }
            try {
                var file = File.new_for_path (Path.build_filename (directory, "brightness"));
                monitor = file.monitor_file (FileMonitorFlags.NONE);
                monitor.changed.connect (on_changed);
            } catch (Error error) {
                warning ("%s: %s", directory, error.message);
            }
            read ();
        }

        public override void set_value (double value) {
            // Never fully off, which would leave nothing to see the slider with.
            uint level = (uint) double.max (1, Math.round (value / 100 * maximum));
            var path = Path.build_filename (directory, "brightness");
            if (Posix.access (path, Posix.W_OK) == 0) {
                var file = FileStream.open (path, "w");
                if (file != null) {
                    file.puts (level.to_string ());
                }
            } else {
                ask_logind.begin (level);
            }
        }

        // logind lets the person at the screen change it without root.
        private async void ask_logind (uint level) {
            try {
                var bus = yield Bus.get (BusType.SYSTEM);
                yield bus.call ("org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
                    "org.freedesktop.login1.Session", "SetBrightness",
                    new Variant ("(ssu)", "backlight", Path.get_basename (directory), level),
                    null, DBusCallFlags.NONE, -1);
            } catch (Error error) {
                warning ("brightness: %s", error.message);
            }
        }

        private void on_changed () {
            read ();
        }

        private void read () {
            int percent = (int) Math.round (number_in ("brightness") / maximum * 100);
            var object = new Json.Object ();
            object.set_string_member ("text", percent.to_string ());
            object.set_int_member ("value", percent);
            object.set_string_member ("key", percent.to_string ());
            publish (object);
        }

        private double number_in (string file) {
            string content;
            try {
                FileUtils.get_contents (Path.build_filename (directory, file), out content);
            } catch (FileError error) {
                return 0;
            }
            return double.parse (content.strip ());
        }

        private static string first_device () {
            try {
                return Dir.open (DEVICES).read_name () ?? "";
            } catch (FileError error) {
                return "";
            }
        }
    }
}
