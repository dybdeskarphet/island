// What is playing, from any player that speaks MPRIS.
namespace Island {
    public class MediaProvider : Provider {
        private AstalMpris.Mpris mpris;
        // The player on show, which stays until another one starts playing.
        private AstalMpris.Player? current = null;
        private PlayerFilter filter;

        public MediaProvider (PlayerFilter filter) {
            this.filter = filter;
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

        // The most preferred playing player, or else the one shown before, or any that remains.
        private void choose () {
            AstalMpris.Player? playing = null;
            AstalMpris.Player? idle = null;
            bool current_stays = false;
            foreach (unowned AstalMpris.Player player in mpris.players) {
                int rank = rank_of (player);
                if (rank < 0) {
                    continue;
                }
                current_stays = current_stays || player == current;
                if (player.playback_status == AstalMpris.PlaybackStatus.PLAYING) {
                    if (playing == null || rank < rank_of (playing)
                        || (rank == rank_of (playing) && player == current)) {
                        playing = player;
                    }
                } else if (idle == null || rank < rank_of (idle)) {
                    idle = player;
                }
            }
            if (playing != null) {
                current = playing;
            } else if (!current_stays) {
                current = idle;
            }
        }

        private int rank_of (AstalMpris.Player player) {
            return filter.rank (player.bus_name, player.identity ?? "");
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
            // The cover may arrive after the title, and the popup should then redraw.
            object.set_string_member ("key", "%s\n%s\n%s".printf (current.title,
                current.artist ?? "", current.cover_art ?? ""));
            publish (object);
        }
    }
}
