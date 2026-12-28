// Checks how lines printed by users' commands are understood.
private void test_plain () {
    var output = Island.Output.parse ("  42 \n");
    assert (output.text == "42" && output.value == 42 && !output.active && !output.alert);
    assert (Island.Output.parse ("on").active);
}

private void test_json () {
    var output = Island.Output.parse (
        """{"text": "92°C", "class": "critical", "percentage": 92, "alert": true}""");
    assert (output.text == "92°C" && output.value == 92 && output.alert);
    assert (output.classes.length == 1 && output.classes[0] == "critical");
}

private void test_not_json () {
    assert (Island.Output.parse ("{ half").text == "{ half");
}

private void test_active () {
    assert (Island.Output.parse ("1").active);
    // A JSON count of 1 is a number, not a switch.
    assert (!Island.Output.parse ("""{"text": "1"}""").active);
    assert (Island.Output.parse ("""{"text": "1", "active": true}""").active);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/output/plain", test_plain);
    Test.add_func ("/output/json", test_json);
    Test.add_func ("/output/not-json", test_not_json);
    Test.add_func ("/output/active", test_active);
    Test.add_func ("/output/not-a-number", () => {
        foreach (unowned string printed in new string[] { "nan", "inf", "-inf" }) {
            var output = Island.Output.parse (printed);
            assert (!output.has_value && output.value == 0);
        }
    });

    return Test.run ();
}
