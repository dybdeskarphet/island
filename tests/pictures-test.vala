// Checks that pictures are shrunk and cut square.
private void test_square () {
    var wide = new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, 400, 200);
    wide.fill (0x336699ff);

    var cut = Island.Pictures.square (wide, 96);
    var small = Island.Pictures.square (new Gdk.Pixbuf (Gdk.Colorspace.RGB, true, 8, 10, 30), 96);

    assert (cut.width == 96 && cut.height == 96);
    assert (small.width == 10 && small.height == 10);
}

private void test_thumbnail () {
    var path = Path.build_filename (Environment.get_tmp_dir (), "island-pictures-test.png");
    try {
        new Gdk.Pixbuf (Gdk.Colorspace.RGB, false, 8, 640, 360).save (path, "png");
    } catch (Error error) {
        assert_not_reached ();
    }

    var thumbnail = Island.Pictures.thumbnail (path);
    FileUtils.unlink (path);

    assert (thumbnail.width == 96 && thumbnail.height == 96);
    assert (Island.Pictures.thumbnail ("/nowhere") == null);
    // Neither is a regular file, so neither is opened.
    assert (Island.Pictures.thumbnail ("/dev/zero") == null);
    assert (Island.Pictures.thumbnail ("/") == null);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/pictures/square", test_square);
    Test.add_func ("/pictures/thumbnail", test_thumbnail);
    return Test.run ();
}
