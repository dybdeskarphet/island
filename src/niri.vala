// Follows niri's event stream and keeps the workspaces and window titles up to date.
namespace Island {
    public class Workspace {
        public int64 id;
        public int64 index;
        public string output;
        public bool is_active;
        public bool is_focused;
        public bool is_urgent;
        // Zero when the workspace is empty.
        public int64 window_id;
    }

    public class Niri : Object {
        public signal void changed ();
        // The user's focus went to a window or another workspace.
        public signal void focus_moved ();
        // A screen share started, changed or stopped.
        public signal void casts_changed ();

        private List<Workspace> workspaces = new List<Workspace> ();
        // Screen shares by stream, with the asking process, or zero where niri doesn't know it.
        private HashTable<int64?, int64?> casts =
            new HashTable<int64?, int64?> (int64_hash, int64_equal);
        private HashTable<int64?, string> titles =
            new HashTable<int64?, string> (int64_hash, int64_equal);
        private HashTable<int64?, string> apps =
            new HashTable<int64?, string> (int64_hash, int64_equal);

        // Workspaces of one monitor, in the order niri shows them.
        public List<unowned Workspace> workspaces_on (string output) {
            var result = new List<unowned Workspace> ();
            foreach (unowned Workspace workspace in workspaces) {
                if (workspace.output == output) {
                    result.insert_sorted (workspace, (a, b) => (int) (a.index - b.index));
                }
            }
            return result;
        }

        public string title_on (string output) {
            foreach (unowned Workspace workspace in workspaces) {
                if (workspace.output == output && workspace.is_active) {
                    return titles.lookup (workspace.window_id) ?? "";
                }
            }
            return "";
        }

        // One entry for each screen share that shows something.
        public int64[] cast_processes () {
            int64[] result = {};
            casts.foreach ((stream, process) => result += process);
            return result;
        }

        // False until niri has told us about the monitor.
        public bool is_empty (string output) {
            foreach (unowned Workspace workspace in workspaces) {
                if (workspace.output == output && workspace.is_active) {
                    return workspace.window_id == 0;
                }
            }
            return false;
        }

        public string focused_output () {
            foreach (unowned Workspace workspace in workspaces) {
                if (workspace.is_focused) {
                    return workspace.output;
                }
            }
            return "";
        }

        // The window of an application, by any of the names it may go by, or zero.
        public int64 window_of (string[] names) {
            int64 found = 0;
            foreach (unowned string name in names) {
                var wanted = name.down ();
                apps.foreach ((id, app) => {
                    // "org.ferdium.Ferdium" also goes by "ferdium".
                    var actual = app.down ();
                    if (wanted != "" && found == 0
                        && (actual == wanted || actual.has_suffix ("." + wanted))) {
                        found = id;
                    }
                });
            }
            return found;
        }

        public async void focus_app (string[] names) {
            var id = window_of (names);
            var path = Environment.get_variable ("NIRI_SOCKET");
            if (id == 0 || path == null) {
                return;
            }
            try {
                var client = new SocketClient ();
                var connection = yield client.connect_async (new UnixSocketAddress (path));
                var request = "{\"Action\":{\"FocusWindow\":{\"id\":%s}}}\n"
                    .printf (id.to_string ());
                yield connection.output_stream.write_all_async (
                    request.data, Priority.DEFAULT, null, null);
                // Reading the reply makes sure niri had the request before we hang up.
                yield new DataInputStream (connection.input_stream).read_line_async ();
            } catch (Error error) {
                warning ("niri: %s", error.message);
            }
        }

        public async void listen () {
            var path = Environment.get_variable ("NIRI_SOCKET");
            if (path == null) {
                warning ("NIRI_SOCKET is not set, so workspaces and titles stay empty");
                return;
            }

            try {
                var client = new SocketClient ();
                var connection = yield client.connect_async (new UnixSocketAddress (path));
                yield connection.output_stream.write_all_async (
                    "\"EventStream\"\n".data, Priority.DEFAULT, null, null);

                var input = new DataInputStream (connection.input_stream);
                string? line;
                while ((line = yield input.read_line_async ()) != null) {
                    handle_event (line);
                }
                warning ("niri closed the event stream");
            } catch (Error error) {
                warning ("niri: %s", error.message);
            }
        }

        // One line of the stream. Events we don't use are ignored.
        public void handle_event (string line) {
            var parser = new Json.Parser ();
            try {
                parser.load_from_data (line);
            } catch (Error error) {
                warning ("niri: %s", error.message);
                return;
            }

            var root = parser.get_root ().get_object ();
            foreach (unowned string name in root.get_members ()) {
                if (name == "Ok") {
                    continue;
                }
                var event = root.get_object_member (name);
                if (apply (name, event)) {
                    changed ();
                }
                if (moves_focus (name, event)) {
                    focus_moved ();
                }
            }
        }

        private static bool moves_focus (string name, Json.Object event) {
            switch (name) {
                case "WindowFocusChanged":
                    // No id means focus left the windows, which happens when the island takes it.
                    return !event.get_null_member ("id");
                case "WorkspaceActivated":
                    return event.get_boolean_member ("focused");
                default:
                    return false;
            }
        }

        private bool apply (string name, Json.Object event) {
            switch (name) {
                case "WorkspacesChanged":
                    replace_workspaces (event.get_array_member ("workspaces"));
                    return true;
                case "WorkspaceActivated":
                    activate (event.get_int_member ("id"), event.get_boolean_member ("focused"));
                    return true;
                case "WorkspaceActiveWindowChanged":
                    var owner = find (event.get_int_member ("workspace_id"));
                    if (owner != null) {
                        owner.window_id = id_member (event, "active_window_id");
                    }
                    return true;
                case "WorkspaceUrgencyChanged":
                    var urgent = find (event.get_int_member ("id"));
                    if (urgent != null) {
                        urgent.is_urgent = event.get_boolean_member ("urgent");
                    }
                    return true;
                case "WindowsChanged":
                    titles.remove_all ();
                    apps.remove_all ();
                    foreach (var node in event.get_array_member ("windows").get_elements ()) {
                        store_title (node.get_object ());
                    }
                    return true;
                case "WindowOpenedOrChanged":
                    store_title (event.get_object_member ("window"));
                    return true;
                case "WindowClosed":
                    titles.remove (event.get_int_member ("id"));
                    apps.remove (event.get_int_member ("id"));
                    return true;
                case "CastsChanged":
                    casts.remove_all ();
                    foreach (var node in event.get_array_member ("casts").get_elements ()) {
                        store_cast (node.get_object ());
                    }
                    casts_changed ();
                    return false;
                case "CastStartedOrChanged":
                    store_cast (event.get_object_member ("cast"));
                    casts_changed ();
                    return false;
                case "CastStopped":
                    casts.remove (event.get_int_member ("stream_id"));
                    casts_changed ();
                    return false;
                default:
                    return false;
            }
        }

        private void store_cast (Json.Object cast) {
            var stream = cast.get_int_member ("stream_id");
            // A share that may pick its target later shows nothing until it has.
            if (cast.get_object_member ("target").has_member ("Nothing")) {
                casts.remove (stream);
            } else {
                casts.insert (stream, id_member (cast, "pid"));
            }
        }

        private void replace_workspaces (Json.Array array) {
            workspaces = new List<Workspace> ();
            foreach (var node in array.get_elements ()) {
                var object = node.get_object ();
                var workspace = new Workspace ();
                workspace.id = object.get_int_member ("id");
                workspace.index = object.get_int_member ("idx");
                workspace.output = text_member (object, "output");
                workspace.is_active = object.get_boolean_member ("is_active");
                workspace.is_focused = object.get_boolean_member ("is_focused");
                workspace.is_urgent = object.get_boolean_member ("is_urgent");
                workspace.window_id = id_member (object, "active_window_id");
                workspaces.append ((owned) workspace);
            }
        }

        private void activate (int64 id, bool focused) {
            var target = find (id);
            if (target == null) {
                return;
            }
            foreach (unowned Workspace workspace in workspaces) {
                if (workspace.output == target.output) {
                    workspace.is_active = workspace.id == id;
                }
                if (focused) {
                    workspace.is_focused = workspace.id == id;
                }
            }
        }

        private unowned Workspace? find (int64 id) {
            foreach (unowned Workspace workspace in workspaces) {
                if (workspace.id == id) {
                    return workspace;
                }
            }
            return null;
        }

        private void store_title (Json.Object window) {
            titles.insert (window.get_int_member ("id"), text_member (window, "title"));
            if (window.has_member ("app_id")) {
                apps.insert (window.get_int_member ("id"), text_member (window, "app_id"));
            }
        }

        // niri sends null for a missing id or string.
        private static int64 id_member (Json.Object object, string name) {
            return object.get_null_member (name) ? 0 : object.get_int_member (name);
        }

        private static string text_member (Json.Object object, string name) {
            return object.get_null_member (name) ? "" : object.get_string_member (name);
        }
    }
}
