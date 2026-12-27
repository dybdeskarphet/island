// Pictures that only exist in memory, which a card finds by name.
namespace Island {
    public class Pictures : Object {
        public const string PREFIX = "memory:";

        private static HashTable<string, Gdk.Paintable>? table = null;
        private static uint serial = 0;
        // Twice the biggest size a card shows one at, for sharp screens.
        private const int THUMBNAIL = 96;

        // A picture file, shrunk and cut square, so that rounded corners fit any shape and a
        // large cover doesn't stay in memory at full size.
        public static Gdk.Texture? thumbnail (string path) {
            int width, height;
            if (Gdk.Pixbuf.get_file_info (path, out width, out height) == null
                || width < 1 || height < 1) {
                return null;
            }
            double scale = double.min (1.0, (double) THUMBNAIL / int.min (width, height));
            try {
                return square (new Gdk.Pixbuf.from_file_at_scale (path,
                    int.max (1, (int) Math.round (width * scale)),
                    int.max (1, (int) Math.round (height * scale)), false), THUMBNAIL);
            } catch (Error error) {
                warning ("%s: %s", path, error.message);
                return null;
            }
        }

        // The middle of a picture, as a square no bigger than "largest".
        public static Gdk.Texture square (Gdk.Pixbuf picture, int largest) {
            int side = int.min (picture.width, picture.height);
            var cut = new Gdk.Pixbuf.subpixbuf (picture, (picture.width - side) / 2,
                (picture.height - side) / 2, side, side);
            if (side > largest) {
                cut = cut.scale_simple (largest, largest, Gdk.InterpType.BILINEAR);
            }
            return new Gdk.MemoryTexture (cut.width, cut.height,
                cut.has_alpha ? Gdk.MemoryFormat.R8G8B8A8 : Gdk.MemoryFormat.R8G8B8,
                cut.read_pixel_bytes (), cut.rowstride);
        }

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
