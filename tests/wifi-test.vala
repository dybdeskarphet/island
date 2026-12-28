// Checks how networks become rows, and which cables count.
private void test_rows () {
    var network = new Island.WifiNetwork ();
    network.path = "/net/1";
    network.name = "Cafe";
    network.security = "psk";
    network.signal_level = -6000;

    var row = Island.WifiProvider.row (network, null);
    assert (row.get_string_member ("state") == "secured");
    assert (row.get_string_member ("kind") == "locked-3");
    assert (row.get_string_member ("section") == "available");

    network.saved = "/known/1";
    assert (Island.WifiProvider.row (network, null).get_string_member ("state") == "saved");
    assert (Island.WifiProvider.row (network, "failed").get_string_member ("state") == "failed");
    network.connected = true;
    assert (Island.WifiProvider.row (network, null).get_string_member ("section") == "connected");

    assert (Island.WifiProvider.bars (-4000) == 4);
    assert (Island.WifiProvider.bars (-7000) == 2);
    assert (Island.WifiProvider.bars (-9000) == 1);
}

// A folder shaped like one of /sys/class/net.
private void port (string root, string name, bool real, bool radio, string carrier) {
    var folder = Path.build_filename (root, name);
    DirUtils.create_with_parents (folder, 0700);
    try {
        FileUtils.set_contents (Path.build_filename (folder, "type"), "1\n");
        FileUtils.set_contents (Path.build_filename (folder, "carrier"), carrier + "\n");
    } catch (FileError error) {
        assert_not_reached ();
    }
    if (real) {
        DirUtils.create (Path.build_filename (folder, "device"), 0700);
    }
    if (radio) {
        DirUtils.create (Path.build_filename (folder, "wireless"), 0700);
    }
}

private void test_cables () {
    string root;
    try {
        root = DirUtils.make_tmp ("island-net-XXXXXX");
    } catch (FileError error) {
        assert_not_reached ();
    }
    port (root, "eth0", true, false, "1");
    port (root, "eth1", true, false, "0");
    port (root, "wlan0", true, true, "1");
    port (root, "bridge0", false, false, "1");
    var names = Island.Wired.connected (root);
    assert (names.length == 1 && names[0] == "eth0");
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/wifi/rows", test_rows);
    Test.add_func ("/wifi/cables", test_cables);
    return Test.run ();
}
