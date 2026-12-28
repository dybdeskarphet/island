// Plays niri on a socket of its own: drops the island, takes it back, then goes away.
private string workspace (int id) {
    return "{\"Ok\":\"Handled\"}\n{\"WorkspacesChanged\":{\"workspaces\":[{\"id\":%d,\"idx\":1,"
        .printf (id)
        + "\"output\":\"A\",\"is_active\":true,\"is_focused\":true,\"is_urgent\":false,"
        + "\"active_window_id\":null}]}}\n";
}

private async void serve (SocketListener listener) {
    try {
        for (int id = 1; id <= 2; id++) {
            var connection = yield listener.accept_async ();
            yield new DataInputStream (connection.input_stream).read_line_async ();
            yield connection.output_stream.write_all_async (
                workspace (id).data, Priority.DEFAULT, null, null);
            // Time for the island to read it before the connection goes.
            Timeout.add (50, serve.callback);
            yield;
            yield connection.close_async ();
        }
        listener.close ();
    } catch (Error error) {
        assert_not_reached ();
    }
}

int main (string[] args) {
    Test.init (ref args);

    Test.add_func ("/niri-stream/reconnect", () => {
        // One word for each time it goes, however many tries follow, and one for its return.
        Test.expect_message (null, LogLevelFlags.LEVEL_WARNING, "*trying again*");
        Test.expect_message (null, LogLevelFlags.LEVEL_MESSAGE, "*is back*");
        Test.expect_message (null, LogLevelFlags.LEVEL_WARNING, "*trying again*");
        string folder;
        var listener = new SocketListener ();
        try {
            folder = DirUtils.make_tmp ("island-XXXXXX");
            listener.add_address (new UnixSocketAddress (folder + "/niri.sock"),
                SocketType.STREAM, SocketProtocol.DEFAULT, null, null);
        } catch (Error error) {
            assert_not_reached ();
        }
        Environment.set_variable ("NIRI_SOCKET", folder + "/niri.sock", true);

        var niri = new Island.Niri ();
        var loop = new MainLoop ();
        var seen = new StringBuilder ();
        niri.changed.connect (() => {
            var workspaces = niri.workspaces_on ("A");
            seen.append_printf ("%lld ", workspaces.length () > 0 ? workspaces.data.id : 0);
            // Nothing is left to show once niri can't be had at all.
            if (workspaces.length () == 0) {
                loop.quit ();
            }
        });
        serve.begin (listener);
        niri.listen.begin ();
        var limit = Timeout.add_seconds (5, () => {
            assert_not_reached ();
        });
        loop.run ();
        Source.remove (limit);

        // The first drop blanks nothing: the second state simply takes over.
        assert (seen.str == "1 2 0 ");
        Test.assert_expected_messages ();
        FileUtils.remove (folder + "/niri.sock");
        DirUtils.remove (folder);
    });

    return Test.run ();
}
