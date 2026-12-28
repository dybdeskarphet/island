// Checks what a card shows for a module's settings and what its source reported.
private Island.Settings settings (string json) {
    var parser = new Json.Parser ();
    try {
        parser.load_from_data (json);
    } catch (Error error) {
        assert_not_reached ();
    }
    return new Island.Settings (parser.get_root ().get_object ());
}

private Island.View view (string module, string line, string? overrides = null) {
    return Island.View.of (settings (module),
        overrides != null ? settings (overrides) : null, Island.Output.parse (line));
}

private void test_templates () {
    var shown = view ("""{"title": "{} is {value}", "subtitle": "{name} {missing}"}""",
        """{"text": "vol", "value": 40, "name": "x"}""");

    assert (shown.title == "vol is 40");
    assert (shown.subtitle == "x ");
}

private void test_words_for_codes () {
    var words = """{"subtitle": "{event} {name}", "words": {"event": {"joined": "Katıldı"}}}""";
    var line = """{"event": "joined", "name": "joined"}""";

    // Only the named field is put into words, and a code without one stays.
    assert (view (words, line).subtitle == "Katıldı joined");
    assert (view (words, """{"event": "left"}""").subtitle == "left ");
    assert (view ("""{"exec": "x"}""", line, words).subtitle == "Katıldı joined");
}

private void test_order_of_precedence () {
    var module = """{"title": "mine", "states": {"on": {"title": "state"}},
        "popup": {}}""";

    assert (view (module, "off").title == "mine");
    assert (view (module, "on").title == "state");
    assert (view (module, """{"state": "on", "title": "printed"}""").title == "printed");
    assert (view (module, """{"title": "printed"}""", """{"title": "popup"}""").title == "popup");
}

private void test_plain_command_shows_its_text () {
    assert (view ("""{"exec": "x"}""", "92°C").title == "92°C");
    assert (view ("""{"icon": "x"}""", "92°C").title == "");
}

private void test_icons_follow_the_value () {
    var module = """{"icons": ["low", "mid", "high"], "states": {"muted": {"icon": "off"}}}""";

    assert (view (module, """{"value": 0}""").icon == "low");
    assert (view (module, """{"value": 50}""").icon == "mid");
    assert (view (module, """{"value": 100}""").icon == "high");
    assert (view (module, """{"value": 100, "state": "muted"}""").icon == "off");
}

private void test_bar () {
    assert (view ("""{"type": "slider", "max": 50}""", """{"value": 25}""").value == 0.5);
    assert (view ("""{"value": "{value}"}""", """{"value": 30}""").value == 0.3);
    // A source that reports a number gets no bar unless asked.
    assert (view ("{}", """{"value": 30}""").value < 0);
    // Asking for a number that wasn't printed gets none, not an empty bar.
    assert (view ("""{"value": "{value}"}""", """{"text": ""}""").value < 0);
}

private void test_states_become_classes () {
    var muted = view ("{}", """{"state": "muted", "class": "extra"}""");

    assert ("muted" in muted.classes && "extra" in muted.classes);
    assert (view ("{}", "92°C").classes.length == 0);
    assert (view ("""{"states": {"off": {"hidden": true}}}""", "off").hidden);
}

private void test_rows () {
    var item = settings ("""{"id": "a", "kind": "mouse", "state": "saved", "title": "{x} Mouse",
        "note": "80%"}""");
    var row = settings ("""{"note": "{note} left", "kinds": {"default": {"icon": "?"},
        "mouse": {"icon": "M"}}, "states": {"saved": {"subtitle": "Saved", "class": "old",
        "buttons-shown": "on-right-click"}}}""");
    var view = Island.View.of_row (item, row);
    // A name is shown as it is, even if it looks like a template.
    assert (view.title == "{x} Mouse");
    assert (view.icon == "M");
    assert (view.note == "80% left");
    assert (view.subtitle == "Saved");
    assert (view.buttons_shown == "on-right-click");
    assert ("old" in view.classes);
    assert (view.value < 0);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/view/rows", test_rows);
    Test.add_func ("/view/templates", test_templates);
    Test.add_func ("/view/words", test_words_for_codes);
    Test.add_func ("/view/precedence", test_order_of_precedence);
    Test.add_func ("/view/plain-command", test_plain_command_shows_its_text);
    Test.add_func ("/view/icons", test_icons_follow_the_value);
    Test.add_func ("/view/bar", test_bar);
    Test.add_func ("/view/classes", test_states_become_classes);
    return Test.run ();
}
