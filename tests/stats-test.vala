// Checks how readings from the kernel and UPower are understood.
private void test_cpu () {
    uint64 total, idle;
    // The guest times at the end are already counted in the user time.
    assert (Island.CpuProvider.parse ("cpu  10 0 5 80 5 0 0 0 7 0\ncpu0 1 2\n",
        out total, out idle));
    assert (total == 100);
    assert (idle == 85);
    assert (!Island.CpuProvider.parse ("", out total, out idle));
    assert (!Island.CpuProvider.parse ("cpu 1 2", out total, out idle));
}

private void test_memory () {
    uint64 total, available;
    assert (Island.MemoryProvider.parse (
        "MemTotal:     1000 kB\nMemFree:   10 kB\nMemAvailable:   250 kB\n",
        out total, out available));
    assert (total == 1000);
    assert (available == 250);
    assert (!Island.MemoryProvider.parse ("nothing", out total, out available));
}

private void add_sensor (string sensors, string entry, string name) {
    var folder = Path.build_filename (sensors, entry);
    DirUtils.create (folder, 0700);
    try {
        FileUtils.set_contents (Path.build_filename (folder, "name"), name + "\n");
        FileUtils.set_contents (Path.build_filename (folder, "temp1_input"), "41000\n");
    } catch (FileError error) {
        assert_not_reached ();
    }
}

private void test_sensor () {
    string sensors;
    try {
        sensors = DirUtils.make_tmp ("island-hwmon-XXXXXX");
    } catch (FileError error) {
        assert_not_reached ();
    }
    string names;
    // Nothing to guess from, as in a virtual machine.
    assert (Island.TemperatureProvider.find (sensors, "", out names) == "");
    assert (names == "");
    add_sensor (sensors, "hwmon0", "nvme");
    assert (Island.TemperatureProvider.find (sensors, "", out names) == "");
    assert (names == "nvme");
    add_sensor (sensors, "hwmon1", "coretemp");
    var processor = Path.build_filename (sensors, "hwmon1", "temp1_input");
    assert (Island.TemperatureProvider.find (sensors, "", out names) == processor);
    var drive = Path.build_filename (sensors, "hwmon0", "temp1_input");
    assert (Island.TemperatureProvider.find (sensors, "nvme", out names) == drive);
    assert (Island.TemperatureProvider.find (sensors, "k10temp", out names) == "");
    foreach (unowned string entry in new string[] { "hwmon0", "hwmon1" }) {
        var folder = Path.build_filename (sensors, entry);
        FileUtils.remove (Path.build_filename (folder, "name"));
        FileUtils.remove (Path.build_filename (folder, "temp1_input"));
        DirUtils.remove (folder);
    }
    DirUtils.remove (sensors);
}

private void test_level () {
    var rising = new Island.Level (80, 90);
    assert (rising.of (79) == "normal");
    assert (rising.of (80) == "warning");
    // Hovering just under a limit keeps the level.
    assert (rising.of (78) == "warning");
    assert (rising.of (76) == "normal");
    assert (rising.of (95) == "critical");
    assert (rising.of (88) == "critical");
    assert (rising.of (86) == "warning");

    var falling = new Island.Level (30, 15, true);
    assert (falling.of (31) == "normal");
    assert (falling.of (30) == "warning");
    assert (falling.of (15) == "critical");
    assert (falling.of (17) == "critical");
    assert (falling.of (19) == "warning");
    assert (falling.of (40) == "normal");
}

private void test_battery () {
    var level = new Island.Level (30, 15, true);
    var low = Island.BatteryProvider.describe (12, 2, 3900, level);
    assert (low.get_string_member ("state") == "discharging");
    assert (low.get_string_member ("class") == "critical");
    assert (low.get_boolean_member ("alert"));
    assert (low.get_string_member ("time") == "1:05");
    assert (low.get_int_member ("hours") == 1 && low.get_int_member ("minutes") == 5);

    var plugged = Island.BatteryProvider.describe (12, 1, 0, level);
    assert (plugged.get_string_member ("key") == "charging");
    assert (!plugged.has_member ("alert"));
    assert (plugged.get_string_member ("time") == "");
}

private void test_processes () {
    string command;
    uint64 ticks;
    assert (Island.ProcessesProvider.parse (
        "42 (a) b) (c) S 1 1 1 0 -1 0 0 0 0 0 7 5 0 0 20 0 1 0 9 1000 250 0\n",
        out command, out ticks));
    assert (command == "a) b) (c");
    assert (ticks == 12);
    assert (!Island.ProcessesProvider.parse ("", out command, out ticks));
    assert (Island.ProcessesProvider.own_pages ("900 250 200 1 0 90 0") == 50);
    assert (Island.ProcessesProvider.own_pages ("") == 0);
    assert (Island.ProcessesProvider.tidy ("/nix/store/x/bin/.island-wrapped") == "island");
    assert (Island.ProcessesProvider.tidy ("/usr/lib/browser --type=tab") == "browser");
}

private void test_mounts () {
    var folders = Island.MountsProvider.parse ("""/dev/sda1 / ext4 rw 0 0
/dev/sda1 /nix/store ext4 ro 0 0
tmpfs /run tmpfs rw 0 0
/dev/loop3 /snap squashfs ro 0 0
/dev/sdb1 /media/My\040Disk vfat rw 0 0
""");
    assert (folders.length == 2);
    assert (folders[0] == "/");
    assert (folders[1] == "/media/My Disk");
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/stats/processes", test_processes);
    Test.add_func ("/stats/mounts", test_mounts);
    Test.add_func ("/stats/cpu", test_cpu);
    Test.add_func ("/stats/memory", test_memory);
    Test.add_func ("/stats/sensor", test_sensor);
    Test.add_func ("/stats/level", test_level);
    Test.add_func ("/stats/battery", test_battery);
    return Test.run ();
}
