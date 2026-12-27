// What is playing, from any player that speaks MPRIS.
namespace Island {
    public class MediaProvider : Provider {
        private AstalMpris.Mpris mpris;
        // The player on show, which stays until another one starts playing.
        private AstalMpris.Player? current = null;

        public MediaProvider () {
            mpris = AstalMpris.Mpris.get_default ();
            mpris.player_added.connect (on_added);
            mpris.player_closed.connect (on_closed);
            foreach (unowned AstalMpris.Player player in mpris.players) {
                follow (player);
            }
            read ();
        }

        public override void run (string action, string id = "") {
            if (current == null) {
                return;
            }
            switch (action) {
                case "play-pause":
                    current.play_pause ();
                    break;
                case "next":
                    current.next ();
                    break;
                case "previous":
                    current.previous ();
                    break;
            }
        }

        private void follow (AstalMpris.Player player) {
            player.notify["playback-status"].connect (read);
            player.notify["title"].connect (read);
            player.notify["artist"].connect (read);
            player.notify["cover-art"].connect (read);
        }

        private void on_added (AstalMpris.Player player) {
            follow (player);
            read ();
        }

        private void on_closed (AstalMpris.Player player) {
            if (current == player) {
                current = null;
            }
            read ();
        }

        private void choose () {
            AstalMpris.Player? first = null;
            foreach (unowned AstalMpris.Player player in mpris.players) {
                // playerctld only repeats one of the others.
                if (player.bus_name.has_suffix ("playerctld")) {
                    continue;
                }
                if (player.playback_status == AstalMpris.PlaybackStatus.PLAYING) {
                    if (current == null
                        || current.playback_status != AstalMpris.PlaybackStatus.PLAYING) {
                        current = player;
                    }
                    return;
                }
                if (first == null) {
                    first = player;
                }
            }
            if (current == null) {
                current = first;
            }
        }

        private void read () {
            choose ();
            var object = new Json.Object ();
            if (current == null || (current.title ?? "") == "") {
                object.set_boolean_member ("visible", false);
                object.set_string_member ("state", "none");
                publish (object);
                return;
            }
            bool playing = current.playback_status == AstalMpris.PlaybackStatus.PLAYING;
            object.set_string_member ("text", current.title);
            object.set_string_member ("title", current.title);
            object.set_string_member ("subtitle", current.artist ?? "");
            object.set_string_member ("image", current.cover_art ?? "");
            object.set_string_member ("state", playing ? "playing" : "paused");
            object.set_string_member ("key", "%s\n%s".printf (current.title, current.artist ?? ""));
            publish (object);
        }
    }
}
