// Checks which command lines are accepted and how the history prints.
private void test_commands () {
    assert (Island.Cli.is_valid ({ "toggle" }));
    assert (Island.Cli.is_valid ({ "show" }));
    assert (!Island.Cli.is_valid ({ "show", "clock" }));
    assert (Island.Cli.is_valid ({ "open", "notification-list" }));
    assert (Island.Cli.is_valid ({ "history", "-j" }));
    assert (Island.Cli.is_valid ({ "dnd", "off" }));
    assert (Island.Cli.is_valid ({ "set", "volume", "+5" }));
    assert (Island.Cli.is_valid ({ "set", "brightness", "40" }));
    assert (Island.Cli.is_valid ({ "run", "media", "next" }));
    assert (!Island.Cli.is_valid ({ "set", "volume", "louder" }));
    assert (!Island.Cli.is_valid ({ "set", "volume", "" }));
    assert (!Island.Cli.is_valid ({ "set", "volume", "nan" }));
    assert (!Island.Cli.is_valid ({ "run", "volume" }));
    assert (!Island.Cli.is_valid ({ "open" }));
    assert (!Island.Cli.is_valid ({ "dnd", "maybe" }));
    assert (!Island.Cli.is_valid ({ "frobnicate" }));
}

private void test_history () {
    var parser = new Json.Parser ();
    try {
        parser.load_from_data ("""[{"time": "T", "app": "a", "summary": "s", "body": ""},
            {"time": "U", "app": "b", "summary": "t", "body": "more"}]""");
    } catch (Error error) {
        assert_not_reached ();
    }
    var history = parser.get_root ().get_array ();

    assert (Island.Cli.format_history (history, false) == "T  a: s\nU  b: t - more\n");
    assert ("\"summary\" : \"s\"" in Island.Cli.format_history (history, true));
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/cli/commands", test_commands);
    Test.add_func ("/cli/history", test_history);
    return Test.run ();
}
