// The battery, as UPower reports it. It sends word of every change, so nothing is polled.
namespace Island {
    public class BatteryProvider : Provider {
        private const string NAME = "org.freedesktop.UPower";
        // All batteries taken together, which is what desktops show.
        private const string DEVICE = "/org/freedesktop/UPower/devices/DisplayDevice";
        private const uint CHARGING = 1;
        private const uint FULL = 4;
        private const uint WAITING_TO_CHARGE = 5;
        private const string SUPPLIES = "/sys/class/power_supply";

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
            var state = describe ((int) Math.round (percentage.get_double ()), code.get_uint32 (),
                time != null ? time.get_int64 () : 0, level);
            state.set_array_member ("items", details (state));
            publish (state);
        }

        // Rows for the battery's page.
        private Json.Array details (Json.Object state) {
            var items = new Json.Array ();
            var charge = row (items, "charge", state.get_string_member ("state"));
            charge.set_int_member ("value", state.get_int_member ("value"));
            var time = state.get_string_member ("time");
            if (time != "") {
                row (items, "time", state.get_string_member ("state"))
                    .set_string_member ("time", time);
            }
            var rate = property ("EnergyRate");
            if (rate != null && rate.get_double () > 0.05) {
                row (items, "power", state.get_string_member ("state"))
                    .set_string_member ("watts", "%.1f".printf (rate.get_double ()));
            }
            var battery = first_battery ();
            if (battery != "") {
                // Some report energy, others charge; the ratio means the same.
                var kind = FileUtils.test (Path.build_filename (battery, "energy_full"),
                    FileTest.EXISTS) ? "energy" : "charge";
                double full = number (battery, kind + "_full");
                double design = number (battery, kind + "_full_design");
                if (full > 0 && design > 0) {
                    row (items, "health", "").set_int_member ("value",
                        (int) Math.round (double.min (1, full / design) * 100));
                }
                int cycles = (int) number (battery, "cycle_count");
                if (cycles > 0) {
                    row (items, "cycles", "").set_int_member ("cycles", cycles);
                }
            }
            return items;
        }

        private static Json.Object row (Json.Array items, string kind, string state) {
            var item = new Json.Object ();
            item.set_string_member ("id", kind);
            item.set_string_member ("kind", kind);
            item.set_string_member ("state", state);
            item.set_string_member ("section", "details");
            items.add_object_element (item);
            return item;
        }

        // The machine's own battery, not that of a mouse.
        private static string first_battery () {
            try {
                var directory = Dir.open (SUPPLIES);
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    if (entry.has_prefix ("BAT")) {
                        return Path.build_filename (SUPPLIES, entry);
                    }
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            return "";
        }

        private static double number (string folder, string file) {
            string content;
            try {
                FileUtils.get_contents (Path.build_filename (folder, file), out content);
            } catch (FileError error) {
                return 0;
            }
            return double.parse (content.strip ());
        }

        private Variant? property (string name) {
            return proxy != null ? proxy.get_cached_property (name) : null;
        }
    }
}
