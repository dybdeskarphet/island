// The battery, as UPower reports it. It sends word of every change, so nothing is polled.
namespace Island {
    public class BatteryProvider : Provider {
        private const string NAME = "org.freedesktop.UPower";
        // All batteries taken together, which is what desktops show.
        private const string DEVICE = "/org/freedesktop/UPower/devices/DisplayDevice";
        private const uint CHARGING = 1;
        private const uint FULL = 4;
        private const uint WAITING_TO_CHARGE = 5;

        private Level level;
        private DBusProxy? proxy = null;

        public BatteryProvider (Level level) {
            this.level = level;
            connect_to_service.begin ();
        }

        // What modules see for a percentage and UPower's state number.
        public static Json.Object describe (int percent, uint code, int64 seconds, Level level) {
            var state = "discharging";
            if (code == CHARGING) {
                state = "charging";
            } else if (code == FULL || code == WAITING_TO_CHARGE) {
                state = "plugged";
            }
            var object = new Json.Object ();
            object.set_string_member ("text", percent.to_string ());
            object.set_int_member ("value", percent);
            object.set_string_member ("state", state);
            // Popups appear when this changes: on plugging in or out, not for each percent.
            object.set_string_member ("key", state);
            object.set_string_member ("time", duration (seconds));
            var found = level.of (percent);
            if (state == "discharging" && found != Level.NORMAL) {
                object.set_string_member ("class", found);
                object.set_boolean_member ("alert", true);
            }
            return object;
        }

        private static string duration (int64 seconds) {
            if (seconds <= 0) {
                return "";
            }
            int minutes = (int) (seconds / 60);
            return minutes < 60
                ? "%d min".printf (minutes)
                : "%d h %d min".printf (minutes / 60, minutes % 60);
        }

        private async void connect_to_service () {
            try {
                proxy = yield new DBusProxy.for_bus (BusType.SYSTEM, DBusProxyFlags.NONE, null,
                    NAME, DEVICE, NAME + ".Device");
                proxy.g_properties_changed.connect (on_changed);
            } catch (Error error) {
                warning ("battery: %s", error.message);
            }
            read ();
        }

        private void on_changed (Variant changed, string[] invalidated) {
            read ();
        }

        private void read () {
            var present = property ("IsPresent");
            if (present == null || !present.get_boolean ()) {
                var object = new Json.Object ();
                object.set_boolean_member ("visible", false);
                publish (object);
                return;
            }
            var percentage = property ("Percentage");
            var code = property ("State");
            if (percentage == null || code == null) {
                return;
            }
            var time = property (code.get_uint32 () == CHARGING ? "TimeToFull" : "TimeToEmpty");
            publish (describe ((int) Math.round (percentage.get_double ()), code.get_uint32 (),
                time != null ? time.get_int64 () : 0, level));
        }

        private Variant? property (string name) {
            return proxy != null ? proxy.get_cached_property (name) : null;
        }
    }
}
