// Where each tile goes in the grid of the open island.
namespace Island {
    public struct Placement {
        public int column;
        public int row;
        public int width;
        public int height;
    }

    public class Layout {
        // Puts each tile, in the order given, into the first free space after the one before it.
        // Nothing moves back to fill a gap or grows into one, so the grid shows what was written.
        public static Placement[] place (Placement[] sizes, int columns) {
            Placement[] placed = {};
            int column = 0;
            int row = 0;
            foreach (var size in sizes) {
                var tile = Placement () {
                    column = column,
                    row = row,
                    width = size.width.clamp (1, columns),
                    height = int.max (1, size.height)
                };
                while (tile.column + tile.width > columns || !is_free (placed, tile)) {
                    tile.column++;
                    if (tile.column >= columns) {
                        tile.column = 0;
                        tile.row++;
                    }
                }
                placed += tile;
                column = tile.column;
                row = tile.row;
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
