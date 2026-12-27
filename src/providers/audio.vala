// The default speaker or microphone, and the list of speakers, from WirePlumber.
namespace Island {
    public class VolumeProvider : Provider {
        private AstalWp.Endpoint endpoint;
        private bool is_microphone;

        public VolumeProvider (bool is_microphone) {
            this.is_microphone = is_microphone;
            var audio = AstalWp.Wp.get_default ();
            // The same curve as wpctl and most desktops.
            audio.scale = AstalWp.Scale.CUBIC;
            endpoint = is_microphone ? audio.default_microphone : audio.default_speaker;
            // These stand for whichever device is the default, so a switch is a change too.
            endpoint.notify["volume"].connect (read);
            endpoint.notify["mute"].connect (read);
            endpoint.notify["id"].connect (read);
            read ();
        }

        public override void set_value (double value) {
            endpoint.volume = value / 100;
        }

        public override void run (string action, string id = "") {
            if (action == "toggle") {
                endpoint.mute = !endpoint.mute;
            }
        }

        private void read () {
            // With no device there is nothing to show or to mute.
            if (endpoint.id == uint32.MAX) {
                var missing = new Json.Object ();
                missing.set_boolean_member ("visible", false);
                publish (missing);
                return;
            }
            int percent = (int) Math.round (endpoint.volume * 100);
            var state = endpoint.mute ? "muted" : is_microphone ? "live"
                : percent > 100 ? "boosted" : "on";
            var object = new Json.Object ();
            object.set_string_member ("text", percent.to_string ());
            object.set_int_member ("value", percent);
            object.set_string_member ("state", state);
            object.set_string_member ("key", "%d %s".printf (percent, state));
            publish (object);
        }
    }

    public class OutputsProvider : Provider {
        private AstalWp.Audio audio;

        public OutputsProvider () {
            audio = AstalWp.Wp.get_default ().audio;
            audio.speaker_added.connect (on_added);
            audio.speaker_removed.connect (on_removed);
            foreach (unowned AstalWp.Endpoint speaker in audio.speakers) {
                on_added (speaker);
            }
            read ();
        }

        public override void run (string action, string id = "") {
            var speaker = action == "pick" ? audio.get_speaker ((uint) uint64.parse (id)) : null;
            if (speaker != null) {
                speaker.is_default = true;
            }
        }

        private void on_added (AstalWp.Endpoint speaker) {
            speaker.notify["is-default"].connect (read);
            speaker.notify["description"].connect (read);
            read ();
        }

        private void on_removed (AstalWp.Endpoint speaker) {
            read ();
        }

        private void read () {
            var items = new Json.Array ();
            var current = "";
            foreach (unowned AstalWp.Endpoint speaker in audio.speakers) {
                var item = new Json.Object ();
                item.set_string_member ("id", speaker.id.to_string ());
                item.set_string_member ("title", speaker.description ?? "");
                item.set_boolean_member ("active", speaker.is_default);
                items.add_object_element (item);
                if (speaker.is_default) {
                    current = speaker.description ?? "";
                }
            }
            var object = new Json.Object ();
            object.set_string_member ("text", current);
            object.set_array_member ("items", items);
            publish (object);
        }
    }
}
