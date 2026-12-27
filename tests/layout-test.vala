// Checks where tiles land in the grid.
private Island.Placement size (int width, int height) {
    return Island.Placement () { width = width, height = height };
}

private void expect (Island.Placement place, int column, int row) {
    assert (place.column == column && place.row == row);
}

private void test_fills_rows () {
    var placed = Island.Layout.place ({ size (2, 1), size (1, 1), size (1, 1), size (1, 1) }, 4);

    expect (placed[0], 0, 0);
    expect (placed[1], 2, 0);
    expect (placed[2], 3, 0);
    expect (placed[3], 0, 1);
}

private void test_fills_holes_beside_tall_tiles () {
    var placed = Island.Layout.place (
        { size (2, 2), size (2, 1), size (4, 1), size (1, 1) }, 4);

    expect (placed[1], 2, 0);
    expect (placed[2], 0, 2);
    expect (placed[3], 2, 1);
}

private void test_limits_width () {
    var placed = Island.Layout.place ({ size (100, 1), size (0, 0) }, 4);

    assert (placed[0].width == 4);
    assert (placed[1].width == 1 && placed[1].height == 1);
    expect (placed[1], 0, 1);
}

private void expect_size (Island.Placement place, int width, int height) {
    assert (place.width == width && place.height == height);
}

private void test_stretches_into_holes () {
    var placed = Island.Layout.stretch (
        Island.Layout.place ({ size (2, 1), size (1, 1), size (3, 1) }, 4), 4);

    expect_size (placed[1], 2, 1);
    expect_size (placed[2], 4, 1);
}

private void test_stretches_down_and_left () {
    var placed = Island.Layout.stretch (
        Island.Layout.place ({ size (1, 2), size (2, 1), size (1, 1), size (3, 1) }, 4), 4);

    expect_size (placed[2], 1, 1);
    expect_size (placed[3], 3, 1);

    var lone = Island.Layout.stretch (
        Island.Layout.place ({ size (2, 1), size (2, 2) }, 4), 4);
    expect_size (lone[0], 2, 2);
}

private void test_keeps_fixed_sides () {
    var slim = size (3, 1);
    slim.fixed_width = true;
    var placed = Island.Layout.stretch (Island.Layout.place ({ size (4, 1), slim }, 4), 4);

    expect_size (placed[1], 3, 1);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/layout/fills-rows", test_fills_rows);
    Test.add_func ("/layout/fills-holes", test_fills_holes_beside_tall_tiles);
    Test.add_func ("/layout/limits-width", test_limits_width);
    Test.add_func ("/layout/stretches-into-holes", test_stretches_into_holes);
    Test.add_func ("/layout/stretches-down-and-left", test_stretches_down_and_left);
    Test.add_func ("/layout/keeps-fixed-sides", test_keeps_fixed_sides);
    return Test.run ();
}
