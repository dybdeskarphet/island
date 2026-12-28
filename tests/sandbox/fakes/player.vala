// A pretend music player that is always playing, and says when its position is asked for.
[DBus (name = "org.mpris.MediaPlayer2")]
public class Root : Object {
    public string identity { owned get { return "Dummy Player"; } }
    public string desktop_entry { owned get { return "dummy"; } }
}

[DBus (name = "org.mpris.MediaPlayer2.Player")]
public class Player : Object {
    public string playback_status { owned get { return "Playing"; } }
    public bool can_play { get { return true; } }
    public bool can_pause { get { return true; } }
    public bool can_go_next { get { return true; } }
    public bool can_go_previous { get { return true; } }
    public bool can_control { get { return true; } }

    public int64 position {
        get {
            print ("position asked\n");
            return 1000000;
        }
    }

    public HashTable<string, Variant> metadata {
        owned get {
            var table = new HashTable<string, Variant> (str_hash, str_equal);
            table.insert ("mpris:trackid", new ObjectPath ("/track/1"));
            table.insert ("xesam:title", "A Song");
            string[] artists = { "Someone" };
            table.insert ("xesam:artist", artists);
            return table;
        }
    }

    public void play_pause () throws Error {}
    public void next () throws Error {}
    public void previous () throws Error {}
}

void main () {
    try {
        var bus = Bus.get_sync (BusType.SESSION);
        bus.register_object ("/org/mpris/MediaPlayer2", new Root ());
        bus.register_object ("/org/mpris/MediaPlayer2", new Player ());
        Bus.own_name_on_connection (bus, "org.mpris.MediaPlayer2.dummy", BusNameOwnerFlags.NONE);
    } catch (Error error) {
        printerr ("%s\n", error.message);
        return;
    }
    new MainLoop ().run ();
}
