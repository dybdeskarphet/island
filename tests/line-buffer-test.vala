// Checks how a command's output is cut into lines.
private string? feed (Island.LineBuffer buffer, string text) {
    return buffer.feed (text.data);
}

private void test_lines () {
    var buffer = new Island.LineBuffer ();
    assert (feed (buffer, "on") == null);
    assert (feed (buffer, "e\n") == "one");
    assert (feed (buffer, "two\nthree\nfo") == "three");
    assert (feed (buffer, "ur\n\n") == "");
    assert (feed (buffer, "five\n") == "five");
    assert (buffer.finish () == null);
    assert (feed (buffer, "last") == null);
    assert (buffer.finish () == "last");
}

private void test_hostile () {
    var buffer = new Island.LineBuffer ();
    var long_part = new uint8[700000];
    Memory.set (long_part, 'x', long_part.length);
    assert (buffer.feed (long_part) == null);
    assert (buffer.feed (long_part) == null);
    assert (feed (buffer, "\n") == null);
    assert (feed (buffer, "after\n") == "after");

    var broken = buffer.feed ({ 'a', 0xff, '\n' });
    assert (broken != null && broken.validate ());
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/line-buffer/lines", test_lines);
    Test.add_func ("/line-buffer/hostile", test_hostile);
    return Test.run ();
}
