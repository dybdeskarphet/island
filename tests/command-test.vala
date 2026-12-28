// Runs real shell commands to check that output arrives and that nothing is left running.
private void wait_ms (int milliseconds) {
    var loop = new MainLoop ();
    Timeout.add (milliseconds, () => {
        loop.quit ();
        return Source.REMOVE;
    });
    loop.run ();
}

private void test_runs_while_watched () {
    var command = new Island.Command ("echo one; sleep 0.3; echo two", 0);
    int updates = 0;
    command.updated.connect (() => updates++);

    command.refresh ();
    wait_ms (200);
    assert (updates == 0);

    command.watch ();
    wait_ms (600);
    assert (updates == 2 && command.output.text == "two");
    command.unwatch ();
}

private void test_flood_is_held_back () {
    // Numbers without end, so that every line says something new.
    var command = new Island.Command ("seq 1000000000000", 0);
    int updates = 0;
    command.updated.connect (() => updates++);
    command.watch ();
    wait_ms (500);
    assert (updates >= 2 && updates <= 7 && int64.parse (command.output.text) > 100);
    command.unwatch ();
}

private void test_repeated_line_is_one_update () {
    var command = new Island.Command ("while :; do echo same; sleep 0.05; done", 0);
    int updates = 0;
    command.updated.connect (() => updates++);
    command.watch ();
    wait_ms (500);
    assert (updates == 1);
    // Asked again, as after a click, it says so even if nothing changed.
    command.refresh ();
    wait_ms (300);
    assert (updates == 2);
    command.unwatch ();
}

private void test_stop_kills_the_group () {
    try {
        string marker;
        FileUtils.close (FileUtils.open_tmp ("island-XXXXXX", out marker));
        var line = "(sleep 0.6; echo late > '%s') & echo up; wait".printf (marker);
        var command = new Island.Command (line, 0);
        command.watch ();
        wait_ms (300);
        assert (command.output.text == "up");
        command.unwatch ();
        wait_ms (600);

        string content;
        FileUtils.get_contents (marker, out content);
        assert (content == "");
        FileUtils.remove (marker);
    } catch (Error error) {
        assert_not_reached ();
    }
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/command/runs-while-watched", test_runs_while_watched);
    Test.add_func ("/command/flood-is-held-back", test_flood_is_held_back);
    Test.add_func ("/command/repeated-line-is-one-update", test_repeated_line_is_one_update);
    Test.add_func ("/command/stop-kills-the-group", test_stop_kills_the_group);
    return Test.run ();
}
