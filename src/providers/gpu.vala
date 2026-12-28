// How busy the graphics card is, where its driver says: amdgpu does.
namespace Island {
    public class GpuProvider : PollProvider {
        private const string CARDS = "/sys/class/drm";
        private const string BUSY = "device/gpu_busy_percent";

        private Level level;
        private string path;

        // "path" is a file holding a percentage. Empty finds a card that has one.
        public GpuProvider (int interval, Level level, string path) {
            base (interval);
            this.level = level;
            this.path = path != "" ? path : find ();
        }

        protected override void read () {
            var content = contents_of (path).strip ();
            double busy = 0;
            if (content == "" || !double.try_parse (content, out busy)) {
                publish_missing ();
                return;
            }
            publish (reading ((int) Math.round (busy), level));
        }

        private static string find () {
            try {
                var directory = Dir.open (CARDS);
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    var file = Path.build_filename (CARDS, entry, BUSY);
                    if (FileUtils.test (file, FileTest.EXISTS)) {
                        return file;
                    }
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            return "";
        }
    }
}
