// Where each tile goes in the grid of the open island.
namespace Island {
    public struct Placement {
        public int column;
        public int row;
        public int width;
        public int height;
    }

    public class Layout {
        // Puts each tile, in order, into the first free space, so a small tile can fill a hole
        // left beside a tall one.
        public static Placement[] place (Placement[] sizes, int columns) {
            Placement[] placed = {};
            foreach (var size in sizes) {
                var tile = Placement () {
                    width = size.width.clamp (1, columns),
                    height = int.max (1, size.height)
                };
                while (!is_free (placed, tile)) {
                    tile.column++;
                    if (tile.column + tile.width > columns) {
                        tile.column = 0;
                        tile.row++;
                    }
                }
                placed += tile;
            }
            return placed;
        }

        private static bool is_free (Placement[] placed, Placement tile) {
            foreach (var other in placed) {
                if (tile.column < other.column + other.width
                    && other.column < tile.column + tile.width
                    && tile.row < other.row + other.height
                    && other.row < tile.row + tile.height) {
                    return false;
                }
            }
            return true;
        }
    }
}
