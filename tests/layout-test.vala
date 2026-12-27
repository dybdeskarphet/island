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

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/layout/fills-rows", test_fills_rows);
    Test.add_func ("/layout/fills-holes", test_fills_holes_beside_tall_tiles);
    Test.add_func ("/layout/limits-width", test_limits_width);
    return Test.run ();
}
