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

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/output/plain", test_plain);
    Test.add_func ("/output/json", test_json);
    Test.add_func ("/output/not-json", test_not_json);
    return Test.run ();
}
