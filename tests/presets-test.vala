// Checks how the user's modules and the ready-made ones combine.
private const string PRESETS = """{
    "volume": {"type": "slider", "source": "volume", "icon": "v"},
    "mic": {"source": "microphone", "action": "toggle"},
    "days": {"empty": "Nothing planned"},
    "net": {"source": "wifi", "buttons": [{"title": "a"}, {"title": "b"}],
        "row": {"states": {"busy": {"subtitle": "Wait", "class": "busy"},
            "off": {"title": "Off"}}}}
}""";

private HashTable<string, Island.Settings> apply (string json) {
    var modules = new HashTable<string, Island.Settings> (str_hash, str_equal);
    var parser = new Json.Parser ();
    try {
        parser.load_from_data (json);
    } catch (Error error) {
        assert_not_reached ();
    }
    var user = new Island.Settings (parser.get_root ().get_object ());
    foreach (unowned string name in user.keys ()) {
        modules.insert (name, user.child (name));
    }
    Island.Presets.apply (modules, PRESETS);
    return modules;
}

private void test_words_only_preset_stays () {
    var days = apply ("{\"days\": {\"exec\": \"events\"}}").lookup ("days");

    assert (days.text ("empty") == "Nothing planned");
    assert (days.text ("exec") == "events");
}

private void test_adds_presets () {
    var modules = apply ("{}");

    assert (modules.lookup ("volume").text ("source") == "volume");
    assert (modules.lookup ("mic").text ("action") == "toggle");
}

private void test_user_keys_win () {
    var modules = apply ("""{"volume": {"icon": "x", "step": 2}}""");
    var volume = modules.lookup ("volume");

    assert (volume.text ("icon") == "x");
    assert (volume.text ("source") == "volume");
    assert (volume.number ("step", 0, 0, 100) == 2);
}

private void test_one_word_deep_inside () {
    var modules = apply ("""{"net": {"row": {"states": {"busy": {"subtitle": "Bekle"}}},
        "buttons": [{"title": "x"}]}}""");
    var net = modules.lookup ("net");
    var states = net.child ("row").child ("states");

    assert (states.child ("busy").text ("subtitle") == "Bekle");
    assert (states.child ("busy").text ("class") == "busy");
    assert (states.child ("off").text ("title") == "Off");
    assert (net.objects ("buttons").length == 1);
}

private void test_own_command_replaces_preset () {
    var modules = apply ("""{"volume": {"exec": "echo 1"}}""");
    var volume = modules.lookup ("volume");

    assert (!volume.has ("source") && !volume.has ("type"));
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/presets/adds", test_adds_presets);
    Test.add_func ("/presets/user-keys-win", test_user_keys_win);
    Test.add_func ("/presets/one-word", test_one_word_deep_inside);
    Test.add_func ("/presets/own-command", test_own_command_replaces_preset);
    Test.add_func ("/presets/words-only", test_words_only_preset_stays);
    return Test.run ();
}
