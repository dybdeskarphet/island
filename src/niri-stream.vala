// Reads niri's event stream, and finds it again when it drops. niri lets go of a reader that
// falls behind, and tells a new one the whole state.
namespace Island {
    public class NiriStream : Object {
        // The wait before the next try doubles each time, up to the longest.
        private const int FIRST_WAIT_MS = 100;
        private const int LONGEST_WAIT_MS = 30000;

        public signal void line (string text);
        // It couldn't be had again at once, so what was last heard may no longer be true.
        public signal void lost ();

        private string path;

        public NiriStream (string path) {
            this.path = path;
        }

        // Never returns: there is always a stream to read or to wait for.
        public async void follow () {
            int wait = FIRST_WAIT_MS;
            bool down = false;
            while (true) {
                int heard = 0;
                var reason = "niri closed the event stream";
                try {
                    var client = new SocketClient ();
                    var connection = yield client.connect_async (new UnixSocketAddress (path));
                    yield connection.output_stream.write_all_async (
                        "\"EventStream\"\n".data, Priority.DEFAULT, null, null);

                    var input = new DataInputStream (connection.input_stream);
                    string? text;
                    while ((text = yield input.read_line_async ()) != null) {
                        line (text);
                        // The first line only answers the request. A second shows it works.
                        if (++heard == 2) {
                            wait = FIRST_WAIT_MS;
                            if (down) {
                                message ("niri: the event stream is back");
                                down = false;
                            }
                        }
                    }
                } catch (Error error) {
                    reason = error.message;
                }
                // Once for each time it goes, not once for each try.
                if (!down) {
                    warning ("niri: %s; trying again", reason);
                    down = true;
                }
                // One that worked is likely back in a moment, so nothing is blanked for it.
                if (heard < 2) {
                    lost ();
                }
                Timeout.add (wait, follow.callback);
                yield;
                wait = int.min (wait * 2, LONGEST_WAIT_MS);
            }
        }
    }
}
