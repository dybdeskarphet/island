// Network cables that are plugged in, as the kernel reports them.
namespace Island {
    public class Wired : Object {
        public const string INTERFACES = "/sys/class/net";
        // The kernel's number for Ethernet.
        private const string ETHERNET = "1";

        // The names of the real Ethernet ports with a link.
        public static string[] connected (string root = INTERFACES) {
            string[] names = {};
            try {
                var directory = Dir.open (root);
                unowned string? name;
                while ((name = directory.read_name ()) != null) {
                    var folder = Path.build_filename (root, name);
                    // A real device, unlike a bridge or tunnel, and not a radio.
                    if (FileUtils.test (Path.build_filename (folder, "device"), FileTest.EXISTS)
                        && !FileUtils.test (Path.build_filename (folder, "wireless"),
                            FileTest.EXISTS)
                        && read (folder, "type") == ETHERNET && read (folder, "carrier") == "1") {
                        names += name;
                    }
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            return names;
        }

        private static string read (string folder, string file) {
            string content;
            try {
                FileUtils.get_contents (Path.build_filename (folder, file), out content);
            } catch (FileError error) {
                return "";
            }
            return content.strip ();
        }
    }
}
