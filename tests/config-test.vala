// Checks that settings are read and that bad input never breaks the defaults.
private Island.Config? load (string json) {
    try {
        string path;
        FileUtils.close (FileUtils.open_tmp ("island-XXXXXX.json", out path));
        FileUtils.set_contents (path, json);
        var config = Island.Config.load (path);
        FileUtils.remove (path);
        return config;
    } catch (Error error) {
        assert_not_reached ();
    }
}

private void expect_warning () {
    Test.expect_message (null, LogLevelFlags.LEVEL_WARNING, "*");
}

private void test_reads_values () {
    var config = load ("""{
        "margin-top": 0, "auto-hide": true, "monitors": ["eDP-1"],
        "animation": {"stiffness": 200, "damping": 20.5},
        "expanded": ["clock", "wifi", "mic"], "columns": 6,
        "modules": {"mic": {"type": "toggle"}}
    }""");

    assert (config.margin_top == 0);
    assert (config.auto_hide);
    assert (config.monitors.length == 1 && config.monitors[0] == "eDP-1");
    assert (config.expanded.length == 3 && config.expanded[2] == "mic");
    assert (config.columns == 6 && config.cell_size == 76);
    assert (config.modules.lookup ("mic").text ("type") == "toggle");
    assert (config.stiffness == 200 && config.damping == 20.5);
    assert (config.hotspot_height == 2);
}

private void test_bad_values () {
    expect_warning ();
    expect_warning ();
    expect_warning ();
    var config = load ("""{"margin-top": -5, "idle": "clock", "nonsense": 1}""");
    Test.assert_expected_messages ();

    assert (config.margin_top == 6);
    assert (config.idle.length == new Island.Config ().idle.length);
}

private void test_broken_file () {
    expect_warning ();
    assert (load ("{ not json") == null);
    expect_warning ();
    assert (load ("[1]") == null);
    Test.assert_expected_messages ();

    var missing = Island.Config.load ("/nonexistent/island.json");
    assert (missing != null && missing.margin_top == 6);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/config/reads-values", test_reads_values);
    Test.add_func ("/config/bad-values", test_bad_values);
    Test.add_func ("/config/broken-file", test_broken_file);
    return Test.run ();
}
