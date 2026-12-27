// Which media players the user wants to see, and in what order of preference.
namespace Island {
    public class PlayerFilter : Object {
        private const string PREFIX = "org.mpris.MediaPlayer2.";

        private string[] allow;
        private string[] deny;

        public PlayerFilter (string[] allow, string[] deny) {
            this.allow = allow;
            this.deny = deny;
        }

        // Lower is preferred. Below zero means never show it.
        public int rank (string bus_name, string identity) {
            var name = bus_name.has_prefix (PREFIX) ? bus_name.substring (PREFIX.length) : bus_name;
            // playerctld only repeats one of the others.
            if (name == "playerctld") {
                return -1;
            }
            foreach (unowned string pattern in deny) {
                if (matches (name, identity, pattern)) {
                    return -1;
                }
            }
            for (int i = 0; i < allow.length; i++) {
                if (matches (name, identity, allow[i])) {
                    return i;
                }
            }
            return allow.length == 0 ? 0 : -1;
        }

        // "firefox" matches the bus name "firefox.instance_1_23" and the identity "Firefox".
        private static bool matches (string name, string identity, string pattern) {
            var wanted = pattern.down ();
            var actual = name.down ();
            return actual == wanted || actual.has_prefix (wanted + ".")
                || identity.down () == wanted;
        }
    }
}
