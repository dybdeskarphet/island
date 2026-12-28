// A pretend UPower with one battery, told what to report through a file: "percent state".
[DBus (name = "org.freedesktop.UPower.Device")]
public class Battery : Object {
    public bool is_present { get; set; default = true; }
    public double percentage { get; set; default = 60; }
    public uint state { get; set; default = 2; }
    public int64 time_to_empty { get; set; default = 2700; }
    public int64 time_to_full { get; set; default = 1500; }
}

void main (string[] args) {
    var control = args[1];
    var battery = new Battery ();
    var path = "/org/freedesktop/UPower/devices/DisplayDevice";
    try {
        var bus = Bus.get_sync (BusType.SYSTEM);
        bus.register_object (path, battery);
        Bus.own_name_on_connection (bus, "org.freedesktop.UPower", BusNameOwnerFlags.NONE);
        Timeout.add (200, () => {
            string content;
            try {
                FileUtils.get_contents (control, out content);
            } catch (FileError e) {
                return true;
            }
            var parts = content.strip ().split (" ");
            if (parts.length != 2) {
                return true;
            }
            double percent = double.parse (parts[0]);
            uint state = (uint) int.parse (parts[1]);
            if (percent == battery.percentage && state == battery.state) {
                return true;
            }
            battery.percentage = percent;
            battery.state = state;
            var changed = new VariantBuilder (VariantType.VARDICT);
            changed.add ("{sv}", "Percentage", new Variant.double (percent));
            changed.add ("{sv}", "State", new Variant.uint32 (state));
            try {
                bus.emit_signal (null, path, "org.freedesktop.DBus.Properties",
                    "PropertiesChanged",
                    new Variant ("(sa{sv}as)", "org.freedesktop.UPower.Device", changed, null));
            } catch (Error e) {
                critical (e.message);
            }
            return true;
        });
        new MainLoop ().run ();
    } catch (Error e) {
        error (e.message);
    }
}
