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
    assert (low.get_string_member ("time") == "1 h 5 min");

    var plugged = Island.BatteryProvider.describe (12, 1, 0, level);
    assert (plugged.get_string_member ("key") == "charging");
    assert (!plugged.has_member ("alert"));
    assert (plugged.get_string_member ("time") == "");
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/stats/cpu", test_cpu);
    Test.add_func ("/stats/memory", test_memory);
    Test.add_func ("/stats/level", test_level);
    Test.add_func ("/stats/battery", test_battery);
    return Test.run ();
}
