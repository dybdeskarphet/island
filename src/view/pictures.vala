// Pictures that only exist in memory, which a card finds by name.
namespace Island {
    public class Pictures : Object {
        public const string PREFIX = "memory:";

        private static HashTable<string, Gdk.Paintable>? table = null;
        private static uint serial = 0;

        // Returns the name to give a card as its image.
        public static string keep (Gdk.Paintable picture) {
            if (table == null) {
                table = new HashTable<string, Gdk.Paintable> (str_hash, str_equal);
            }
            var name = PREFIX + (++serial).to_string ();
            table.insert (name, picture);
            return name;
        }

        public static Gdk.Paintable? find (string name) {
            return table != null ? table.lookup (name) : null;
        }

        public static void drop (string name) {
            if (table != null) {
                table.remove (name);
            }
        }
    }
}
