// Checks where application icons are looked for.
private string place (string root, string relative) {
    var path = Path.build_filename (root, relative);
    DirUtils.create_with_parents (Path.get_dirname (path), 0700);
    try {
        FileUtils.set_contents (path, "x");
    } catch (FileError error) {
        assert_not_reached ();
    }
    return path;
}

private void test_search () {
    string root;
    try {
        root = DirUtils.make_tmp ("island-icons-XXXXXX");
    } catch (FileError error) {
        assert_not_reached ();
    }
    var themed = place (root, "icons/Mine/64x64/apps/chat.svg");
    place (root, "icons/hicolor/48x48/apps/chat.png");
    var fallback = place (root, "icons/hicolor/48x48/apps/mail.png");
    var loose = place (root, "pixmaps/old.png");
    var sideways = place (root, "icons/Base/apps/48/notes.svg");
    try {
        FileUtils.set_contents (Path.build_filename (root, "icons/Mine/index.theme"),
            "[Icon Theme]\nName=Mine\nInherits=Base,hicolor\n");
    } catch (FileError error) {
        assert_not_reached ();
    }
    string[] folders = { root };

    assert (Island.IconFiles.search ("chat", "Mine", folders) == themed);
    assert (Island.IconFiles.search ("mail", "Mine", folders) == fallback);
    assert (Island.IconFiles.search ("old", "Mine", folders) == loose);
    assert (Island.IconFiles.search ("notes", "Mine", folders) == sideways);
    assert (Island.IconFiles.search ("nothing", "Mine", folders) == null);
    assert (Island.IconFiles.find ("../chat") == null);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/icon-files/search", test_search);
    return Test.run ();
}
