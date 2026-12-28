// Whether the screen is being shared or recorded, as niri tells it.
namespace Island {
    public class ScreenShareProvider : Provider {
        private Niri niri;
        private ulong handler = 0;

        public ScreenShareProvider (Niri niri) {
            this.niri = niri;
            handler = niri.casts_changed.connect (read);
            read ();
        }

        // niri's connection outlives this, so the handler has to be removed by hand.
        public override void stop () {
            if (handler != 0) {
                niri.disconnect (handler);
                handler = 0;
            }
        }

        private void read () {
            var processes = niri.cast_processes ();
            string[] apps = {};
            foreach (int64 process in processes) {
                // niri only knows the process of some kinds of screen share.
                var name = process > 0
                    ? contents_of ("/proc/%s/comm".printf (process.to_string ())).strip () : "";
                if (name != "" && !(name in apps)) {
                    apps += name;
                }
            }
            publish_use (processes.length, apps);
        }
    }
}
