// What any program may send: ids, lengths and counts.
private uint32 send (Island.NotificationServer server, uint32 replaces, string summary,
    string[] actions) {
    try {
        return server.receive ("a\nb", replaces, "", summary, "", actions,
            new HashTable<string, Variant> (str_hash, str_equal), -1);
    } catch (Error error) {
        assert_not_reached ();
    }
}

int main (string[] args) {
    Test.init (ref args);

    Test.add_func ("/notification/ids", () => {
        var server = new Island.NotificationServer ();
        assert (send (server, 0, "one", {}) == 1);
        // A client's own id is kept, and counted past.
        assert (send (server, 7, "seven", {}) == 7);
        assert (send (server, 0, "eight", {}) == 8);
        // The largest there is must not leave the next ones without a number.
        assert (send (server, uint32.MAX, "huge", {}) == uint32.MAX);
        assert (send (server, 0, "nine", {}) == 9);
    });

    Test.add_func ("/notification/lengths", () => {
        var server = new Island.NotificationServer ();
        Island.Notification? got = null;
        server.received.connect ((notification) => got = notification);
        string[] actions = {};
        for (int i = 0; i < 50; i++) {
            actions += "key%d".printf (i);
            actions += "Two\nlines";
        }
        send (server, 0, string.nfill (1000, 'x'), actions);
        assert (got.app == "a b");
        assert (got.summary.char_count () == 301 && got.summary.has_suffix ("…"));
        assert (got.actions.length == 16 && got.actions[1] == "Two lines");
    });

    return Test.run ();
}
