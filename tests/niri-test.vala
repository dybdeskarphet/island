// Feeds event lines shaped like niri's and checks the state that comes out.
private const string WORKSPACES = """{"WorkspacesChanged":{"workspaces":[
    {"id":2,"idx":2,"name":null,"output":"A","is_urgent":false,"is_active":false,
     "is_focused":false,"active_window_id":null},
    {"id":1,"idx":1,"name":null,"output":"A","is_urgent":false,"is_active":true,
     "is_focused":true,"active_window_id":7},
    {"id":3,"idx":1,"name":null,"output":"B","is_urgent":false,"is_active":true,
     "is_focused":false,"active_window_id":null}]}}""";

private Island.Niri started () {
    var niri = new Island.Niri ();
    niri.handle_event ("""{"Ok":"Handled"}""");
    niri.handle_event (WORKSPACES);
    niri.handle_event ("""{"WindowsChanged":{"windows":[{"id":7,"title":"editor"}]}}""");
    return niri;
}

private void test_state () {
    var niri = started ();
    var workspaces = niri.workspaces_on ("A");

    assert (workspaces.length () == 2);
    assert (workspaces.nth_data (0).id == 1 && workspaces.nth_data (1).id == 2);
    assert (niri.title_on ("A") == "editor");
    assert (niri.title_on ("B") == "");
    assert (!niri.is_empty ("A") && niri.is_empty ("B"));
    assert (!niri.is_empty ("unknown"));
    assert (niri.focused_output () == "A");
}

private void test_updates () {
    var niri = started ();
    niri.handle_event ("""{"WorkspaceActivated":{"id":2,"focused":true}}""");
    assert (niri.title_on ("A") == "");
    assert (niri.workspaces_on ("B").data.is_active);

    niri.handle_event ("""{"WindowOpenedOrChanged":{"window":{"id":9,"title":null}}}""");
    niri.handle_event (
        """{"WorkspaceActiveWindowChanged":{"workspace_id":2,"active_window_id":7}}""");
    assert (niri.title_on ("A") == "editor");

    niri.handle_event ("""{"WindowClosed":{"id":7}}""");
    assert (niri.title_on ("A") == "");
}

private void test_ignored_events () {
    var niri = started ();
    int changes = 0;
    niri.changed.connect (() => changes++);
    niri.handle_event ("""{"CastsChanged":{"casts":[]}}""");
    assert (changes == 0);
}

private void test_focus () {
    var niri = started ();
    int moves = 0;
    niri.focus_moved.connect (() => moves++);

    niri.handle_event ("""{"WindowFocusChanged":{"id":null}}""");
    niri.handle_event ("""{"WorkspaceActivated":{"id":2,"focused":false}}""");
    assert (moves == 0);

    niri.handle_event ("""{"WindowFocusChanged":{"id":7}}""");
    niri.handle_event ("""{"WorkspaceActivated":{"id":2,"focused":true}}""");
    assert (moves == 2);
}

private void test_casts () {
    var niri = new Island.Niri ();
    int changes = 0;
    niri.casts_changed.connect (() => changes++);
    niri.handle_event ("{\"CastsChanged\": {\"casts\": [{\"stream_id\": 1, \"pid\": 42,"
        + " \"target\": {\"Output\": {\"name\": \"DP-1\"}}}]}}");
    assert (niri.cast_processes ().length == 1);
    assert (niri.cast_processes ()[0] == 42);
    // One that has not picked what to show yet shows nothing.
    niri.handle_event ("{\"CastStartedOrChanged\": {\"cast\": {\"stream_id\": 2,"
        + " \"pid\": null, \"target\": {\"Nothing\": {}}}}}");
    assert (niri.cast_processes ().length == 1);
    niri.handle_event ("{\"CastStartedOrChanged\": {\"cast\": {\"stream_id\": 2,"
        + " \"pid\": null, \"target\": {\"Window\": {\"id\": 7}}}}}");
    assert (niri.cast_processes ().length == 2);
    niri.handle_event ("{\"CastStopped\": {\"stream_id\": 1}}");
    assert (niri.cast_processes ().length == 1);
    assert (changes == 4);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/niri/state", test_state);
    Test.add_func ("/niri/updates", test_updates);
    Test.add_func ("/niri/focus", test_focus);
    Test.add_func ("/niri/ignored-events", test_ignored_events);
    Test.add_func ("/niri/casts", test_casts);
    return Test.run ();
}
