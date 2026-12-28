// Checks how devices become rows.
private Island.BluetoothDevice device (string name, bool paired, bool connected) {
    var result = new Island.BluetoothDevice ();
    result.path = "/dev/" + name;
    result.name = name;
    result.paired = paired;
    result.connected = connected;
    return result;
}

private void test_rows () {
    var devices = new List<Island.BluetoothDevice> ();
    devices.append (device ("zebra", false, false));
    devices.append (device ("mouse", true, false));
    devices.append (device ("", false, false));
    var headset = device ("Headset", true, true);
    headset.battery = 80;
    headset.kind = "audio-headset";
    devices.append (headset);
    devices.append (device ("Apple", false, false));
    var doing = new HashTable<string, string> (str_hash, str_equal);
    doing.insert ("/dev/zebra", "pairing");

    var rows = Island.BluetoothProvider.rows (devices, doing);
    assert (rows.get_length () == 4);
    var first = rows.get_object_element (0);
    assert (first.get_string_member ("title") == "Headset");
    assert (first.get_string_member ("note") == "80%");
    assert (first.get_string_member ("kind") == "audio-headset");
    assert (first.get_string_member ("state") == "connected");
    assert (first.get_string_member ("section") == "connected");
    assert (first.get_boolean_member ("active"));
    assert (rows.get_object_element (1).get_string_member ("title") == "mouse");
    assert (rows.get_object_element (2).get_string_member ("title") == "Apple");
    assert (rows.get_object_element (3).get_string_member ("state") == "pairing");
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/bluetooth/rows", test_rows);
    return Test.run ();
}
