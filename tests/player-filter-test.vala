// Checks which media players are shown, and which is preferred.
private const string SPOTIFY = "org.mpris.MediaPlayer2.spotify";
private const string FIREFOX = "org.mpris.MediaPlayer2.firefox.instance_1_23";

private void test_everything_by_default () {
    var filter = new Island.PlayerFilter ({}, {});

    assert (filter.rank (SPOTIFY, "Spotify") == 0);
    assert (filter.rank ("org.mpris.MediaPlayer2.playerctld", "") < 0);
}

private void test_deny () {
    var filter = new Island.PlayerFilter ({}, { "Firefox" });

    assert (filter.rank (FIREFOX, "") < 0);
    assert (filter.rank (SPOTIFY, "Spotify") == 0);
}

private void test_allow_gives_an_order () {
    var filter = new Island.PlayerFilter ({ "spotify", "firefox" }, {});

    assert (filter.rank (SPOTIFY, "Spotify") == 0);
    assert (filter.rank (FIREFOX, "Mozilla Firefox") == 1);
    assert (filter.rank ("org.mpris.MediaPlayer2.mpv", "mpv") < 0);
}

public int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/player-filter/default", test_everything_by_default);
    Test.add_func ("/player-filter/deny", test_deny);
    Test.add_func ("/player-filter/allow", test_allow_gives_an_order);
    return Test.run ();
}
