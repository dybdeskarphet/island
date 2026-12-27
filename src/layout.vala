// Where each tile goes in the grid of the open island.
namespace Island {
    public enum Side {
        LEFT,
        RIGHT,
        TOP,
        BOTTOM
    }

    public struct Placement {
        public int column;
        public int row;
        public int width;
        public int height;
        // Set for tiles that would look wrong stretched that way.
        public bool fixed_width;
        public bool fixed_height;
    }

    public class Layout {
        // Puts each tile, in order, into the first free space, so a small tile can fill a hole
        // left beside a tall one.
        public static Placement[] place (Placement[] sizes, int columns) {
            Placement[] placed = {};
            foreach (var size in sizes) {
                var tile = Placement () {
                    width = size.width.clamp (1, columns),
                    height = int.max (1, size.height),
                    fixed_width = size.fixed_width,
                    fixed_height = size.fixed_height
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

        // Grows tiles into the cells left empty, so the grid has no holes: first sideways, then
        // up and down.
        public static Placement[] stretch (Placement[] placed, int columns) {
            var result = placed;
            int rows = 0;
            foreach (var tile in placed) {
                rows = int.max (rows, tile.row + tile.height);
            }
            foreach (var side in new Side[] { Side.RIGHT, Side.LEFT, Side.BOTTOM, Side.TOP }) {
                bool grew = true;
                while (grew) {
                    grew = false;
                    for (int i = 0; i < result.length; i++) {
                        var bigger = grown (result[i], side);
                        if (bigger.column >= 0 && bigger.row >= 0
                            && bigger.column + bigger.width <= columns
                            && bigger.row + bigger.height <= rows
                            && is_free (result, bigger, i)) {
                            result[i] = bigger;
                            grew = true;
                        }
                    }
                }
            }
            return result;
        }

        // One cell bigger on one side, unless the tile is fixed that way.
        private static Placement grown (Placement tile, Side side) {
            var bigger = tile;
            bool sideways = side == Side.LEFT || side == Side.RIGHT;
            if (sideways ? tile.fixed_width : tile.fixed_height) {
                bigger.column = -1;
            } else if (sideways) {
                bigger.width++;
                bigger.column -= side == Side.LEFT ? 1 : 0;
            } else {
                bigger.height++;
                bigger.row -= side == Side.TOP ? 1 : 0;
            }
            return bigger;
        }

        private static bool is_free (Placement[] placed, Placement tile, int skip = -1) {
            for (int i = 0; i < placed.length; i++) {
                var other = placed[i];
                if (i != skip && tile.column < other.column + other.width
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
