// Pictures that only exist in memory, which a card finds by name.
namespace Island {
    public class Pictures : Object {
        public const string PREFIX = "memory:";

        private static HashTable<string, Gdk.Paintable>? table = null;
        private static uint serial = 0;
        // Twice the biggest size a card shows one at, for sharp screens.
        private const int THUMBNAIL = 96;
        // Decoding takes four bytes a pixel, and senders choose the file.
        // Sixteen million takes a screenshot of two large screens, in 64 MB while it is shrunk.
        private const int64 MOST_PIXELS = 16000000;
        // Lists are rebuilt often, and decoding a screenshot takes tens of milliseconds.
        private const int REMEMBERED = 64;
        private static HashTable<string, Gdk.Texture>? thumbnails = null;

        // A picture file, shrunk and cut square, so that rounded corners fit any shape and a
        // large cover doesn't stay in memory at full size.
        public static Gdk.Texture? thumbnail (string path) {
            Posix.Stat file;
            // Opening a pipe or a device could freeze the island, and senders choose the path.
            if (Posix.stat (path, out file) != 0 || !Posix.S_ISREG (file.st_mode)) {
                return null;
            }
            if (thumbnails == null) {
                thumbnails = new HashTable<string, Gdk.Texture> (str_hash, str_equal);
            }
            // The size and time tell a rewritten file from the one remembered.
            var key = "%s:%lld:%lld".printf (path, (int64) file.st_size, (int64) file.st_mtime);
            var known = thumbnails.lookup (key);
            if (known != null) {
                return known;
            }
            var made = decode (path);
            if (made != null) {
                if (thumbnails.size () >= REMEMBERED) {
                    thumbnails.remove_all ();
                }
                thumbnails.insert (key, made);
            }
            return made;
        }

        private static Gdk.Texture? decode (string path) {
            int width, height;
            var format = Gdk.Pixbuf.get_file_info (path, out width, out height);
            if (format == null || width < 1 || height < 1
                || (!format.is_scalable () && (int64) width * height > MOST_PIXELS)) {
                return null;
            }
            double scale = (double) THUMBNAIL / int.min (width, height);
            // Only drawings can be enlarged without blurring.
            if (!format.is_scalable ()) {
                scale = double.min (1.0, scale);
            }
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
