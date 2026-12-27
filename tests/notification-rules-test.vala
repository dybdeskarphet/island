// Checks how rules change a notification, and that markup is stripped from it.
private Island.Settings settings (string json) {
    var parser = new Json.Parser ();
    try {
        parser.load_from_data (json);
    } catch (Error error) {
        assert_not_reached ();
    }
    return new Island.Settings (parser.get_root ().get_object ());
}

private int duration (string options, string data) {
    var chosen = Island.NotificationRules.options_for (settings (options), settings (data));
    return (int) chosen.number ("duration-ms", -1, 0, 600000);
}

private void test_urgency () {
    assert (duration ("{}", """{"state": "normal"}""") == 5000);
    assert (duration ("{}", """{"state": "critical"}""") == 0);
    assert (duration ("""{"critical-duration-ms": 9000}""", """{"state": "critical"}""") == 9000);
}

private void test_rules () {
    var options = """{"rules": [
        {"match": {"app": "shot"}, "duration-ms": 3000},
        {"match": {"app": "Shot", "state": "low"}, "duration-ms": 1000},
        {"duration-ms": 1}]}""";

    assert (duration (options, """{"app": "Shot", "state": "normal"}""") == 3000);
    assert (duration (options, """{"app": "Shot", "state": "low"}""") == 1000);
    // A rule without "match" applies to nothing.
    assert (duration (options, """{"app": "other", "state": "normal"}""") == 5000);
}

private void test_sender_time () {
    assert (duration ("{}", """{"state": "normal", "expire": 1200}""") == 1200);
    assert (duration ("{}", """{"state": "critical", "expire": 1200}""") == 0);
}

private void test_markup () {
    assert (Island.NotificationRules.markup ("<b>a</b> & <a href=\"x\">c</a>")
        == "<b>a</b> &amp; c");
    // Tags that don't nest are dropped, not shown broken.
    assert (Island.NotificationRules.markup ("<b><i>x</b></i>") == "x");
    assert (Island.NotificationRules.markup ("<b>x") == "x");
}

private void test_plain () {
    assert (Island.NotificationRules.plain ("<b>a</b> &amp;lt;\nb  <a href=\"x\">c</a>")
        == "a &lt; b c");
    assert (Island.NotificationRules.plain ("2 < 3") == "2 < 3");
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/notification-rules/urgency", test_urgency);
    Test.add_func ("/notification-rules/rules", test_rules);
    Test.add_func ("/notification-rules/plain", test_plain);
    Test.add_func ("/notification-rules/sender-time", test_sender_time);
    Test.add_func ("/notification-rules/markup", test_markup);
    return Test.run ();
}
