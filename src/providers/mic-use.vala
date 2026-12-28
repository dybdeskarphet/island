// Which programs are listening to the microphone.
namespace Island {
    public class MicUseProvider : Provider {
        private AstalWp.Audio audio;

        public MicUseProvider () {
            audio = AstalWp.Wp.get_default ().audio;
            audio.recorder_added.connect (on_added);
            audio.recorder_removed.connect (on_removed);
            foreach (unowned AstalWp.Stream stream in audio.recorders) {
                stream.notify["state"].connect (read);
            }
            read ();
        }

        // WirePlumber outlives this, so the handlers have to be removed by hand.
        public override void stop () {
            audio.recorder_added.disconnect (on_added);
            audio.recorder_removed.disconnect (on_removed);
            foreach (unowned AstalWp.Stream stream in audio.recorders) {
                stream.notify["state"].disconnect (read);
            }
        }

        private void on_added (AstalWp.Stream stream) {
            stream.notify["state"].connect (read);
            read ();
        }

        private void on_removed (AstalWp.Stream stream) {
            stream.notify["state"].disconnect (read);
            read ();
        }

        private void read () {
            int count = 0;
            string[] apps = {};
            foreach (unowned AstalWp.Stream stream in audio.recorders) {
                if (stream.state != AstalWp.NodeState.RUNNING || !is_listener (stream)) {
                    continue;
                }
                count++;
                var name = stream.get_pw_property ("application.name") ?? stream.name ?? "";
                if (name != "" && !(name in apps)) {
                    apps += name;
                }
            }
            publish_use (count, apps);
        }

        private static bool is_listener (AstalWp.Stream stream) {
            // Meters and visualisers record what is played, not what the microphone hears. A
            // link group marks the inside of a virtual device, such as noise suppression, whose
            // users show up by themselves.
            return stream.get_pw_property ("stream.monitor") != "true"
                && stream.get_pw_property ("stream.capture.sink") != "true"
                && stream.get_pw_property ("node.link-group") == null;
        }
    }
}
