// Checks that the spring settles on its target, overshoots only a little and survives stalls.
private const double FRAME = 1.0 / 60.0;

private void test_settles () {
    var spring = new Island.Spring (300, 26);
    spring.snap (100);
    spring.target = 400;
    double highest = 100;

    for (int frame = 0; frame < 120; frame++) {
        spring.advance (FRAME);
        highest = double.max (highest, spring.value);
    }

    assert (spring.at_rest);
    assert (spring.value == 400);
    assert (highest > 400 && highest < 420);
}

private void test_long_frame () {
    var spring = new Island.Spring (300, 26);
    spring.target = 300;
    spring.advance (30);

    assert (spring.value >= 0 && spring.value < 330);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/spring/settles", test_settles);
    Test.add_func ("/spring/long-frame", test_long_frame);
    return Test.run ();
}
