// Limits of the user's own on any report.
private Island.AlertRule rule (string json) {
    var parser = new Json.Parser ();
    try {
        parser.load_from_data (json);
    } catch (Error error) {
        assert_not_reached ();
    }
    return Island.AlertRule.read (new Island.Settings (parser.get_root ().get_object ()));
}

private bool up (Island.AlertRule limit, string line) {
    return limit.judge (Island.Output.parse (line)).alert;
}

public int main (string[] args) {
    Test.init (ref args);

    Test.add_func ("/alert-rule/above-holds", () => {
        var limit = rule ("{\"above\": 80}");
        assert (!up (limit, "79"));
        assert (up (limit, "80"));
        // Just under the limit is still up, well under is not.
        assert (up (limit, "78"));
        assert (!up (limit, "77"));
        assert (!up (limit, "79"));
    });

    Test.add_func ("/alert-rule/below-with-margin", () => {
        var limit = rule ("{\"below\": 2, \"margin\": 1}");
        assert (!up (limit, "2.5"));
        assert (up (limit, "1.5"));
        assert (up (limit, "3"));
        assert (!up (limit, "3.5"));
    });

    Test.add_func ("/alert-rule/no-number-is-no-match", () => {
        assert (!up (rule ("{\"below\": 5}"), "offline"));
    });

    Test.add_func ("/alert-rule/is", () => {
        var limit = rule ("{\"is\": [\"off\", \"disconnected\"]}");
        assert (up (limit, "disconnected"));
        assert (!up (limit, "connected"));
        assert (up (rule ("{\"is\": \"on\"}"), "{\"state\": \"on\"}"));
    });

    Test.add_func ("/alert-rule/all-limits-have-to-hold", () => {
        var limit = rule ("{\"above\": 1, \"is\": \"busy\"}");
        assert (!up (limit, "{\"state\": \"idle\", \"value\": 5}"));
        assert (up (limit, "{\"state\": \"busy\", \"value\": 5}"));
    });

    Test.add_func ("/alert-rule/verdict-replaces-the-source", () => {
        // The source calls 81 a warning; the user calls it critical.
        var report = Island.Output.parse (
            "{\"value\": 81, \"state\": \"warning\", \"alert\": true}");
        var judged = rule ("{\"above\": 80}").judge (report);
        assert (judged.alert);
        assert (judged.field ("state") == "critical");
        assert ("critical" in judged.classes);
        // And the other way round: what the source alerts on may be fine by the user.
        assert (!rule ("{\"above\": 90}").judge (report).alert);
        // A state that is no level stays, for the module's "states".
        var other = rule ("{\"above\": 1, \"level\": \"warning\"}").judge (
            Island.Output.parse ("{\"value\": 5, \"state\": \"muted\"}"));
        assert (other.field ("state") == "muted");
        assert ("warning" in other.classes);
    });

    Test.add_func ("/alert-rule/no-limit-no-rule", () => {
        var settings = new Island.Settings (new Json.Object ());
        assert (Island.AlertRule.read (settings) == null);
    });

    Test.add_func ("/alert-rule/unreadable-limit-is-none", () => {
        Test.expect_message (null, LogLevelFlags.LEVEL_WARNING, "*above*");
        var parser = new Json.Parser ();
        try {
            parser.load_from_data ("{\"above\": \"80\"}");
        } catch (Error error) {
            assert_not_reached ();
        }
        var settings = new Island.Settings (parser.get_root ().get_object ());
        assert (Island.AlertRule.read (settings) == null);
        Test.assert_expected_messages ();
    });

    return Test.run ();
}
