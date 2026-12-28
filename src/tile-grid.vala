// A grid of square cells. Tiles cover one or more of them.
namespace Island {
    public class TileGrid : Gtk.Widget {
        private int columns;
        private int cell;
        private int gap;

        public TileGrid (int columns, int cell, int gap) {
            this.columns = columns;
            this.cell = cell;
            this.gap = gap;
            add_css_class ("grid");
        }

        public void add (Module tile) {
            tile.set_parent (this);
        }

        // Unparenting makes each module detach.
        public void clear () {
            while (get_first_child () != null) {
                get_first_child ().unparent ();
            }
        }

        public override void dispose () {
            clear ();
            base.dispose ();
        }

        public override void measure (Gtk.Orientation orientation, int for_size, out int minimum,
            out int natural, out int minimum_baseline, out int natural_baseline) {
            minimum_baseline = -1;
            natural_baseline = -1;
            if (orientation == Gtk.Orientation.HORIZONTAL) {
                minimum = span (columns);
            } else {
                Module[] tiles;
                var places = arrange (out tiles);
                var rows = row_heights (tiles, places);
                minimum = extent (rows, 0, rows.length);
            }
            natural = minimum;
        }

        public override void size_allocate (int width, int height, int baseline) {
            Module[] tiles;
            var places = arrange (out tiles);
            var rows = row_heights (tiles, places);
            spread (rows, tiles, places, height - extent (rows, 0, rows.length));
            places = Layout.stretch (places, columns);
            int left = (width - span (columns)) / 2;
            for (int i = 0; i < tiles.length; i++) {
                var place = places[i];
                int top = extent (rows, 0, place.row) + (place.row > 0 ? gap : 0);
                var area = Gtk.Allocation () {
                    x = left + place.column * (cell + gap),
                    y = top,
                    width = span (place.width),
                    height = extent (rows, place.row, place.height)
                };
                tiles[i].allocate_size (area, -1);
            }
        }

        private int span (int cells) {
            return cells * cell + (cells - 1) * gap;
        }

        // Hidden tiles take no space, so the others move up.
        private Placement[] arrange (out Module[] tiles) {
            Module[] visible_tiles = {};
            Placement[] sizes = {};
            for (var child = get_first_child (); child != null; child = child.get_next_sibling ()) {
                var tile = child as Module;
                if (tile != null && tile.visible) {
                    visible_tiles += tile;
                    // A slim tile keeps its height, an upright slider its width.
                    sizes += Placement () {
                        width = tile.columns,
                        height = tile.rows,
                        fixed_width = tile.upright,
                        fixed_height = tile.slim
                    };
                }
            }
            tiles = visible_tiles;
            return Layout.place (sizes, columns);
        }

        // A row is one cell high, unless everything in it is slim, such as a slider.
        private int[] row_heights (Module[] tiles, Placement[] places) {
            int count = 0;
            foreach (var place in places) {
                count = int.max (count, place.row + place.height);
            }
            var heights = new int[count];
            for (int i = 0; i < tiles.length; i++) {
                var place = places[i];
                // As tall as it would like to be, which for a list is its rows.
                int needed;
                tiles[i].measure (Gtk.Orientation.VERTICAL, span (place.width), null,
                    out needed, null, null);
                if (!tiles[i].hugs && (!tiles[i].slim || place.height > 1)) {
                    needed = int.max (needed, span (place.height));
                }
                int share = (needed - (place.height - 1) * gap + place.height - 1) / place.height;
                for (int row = place.row; row < place.row + place.height; row++) {
                    heights[row] = int.max (heights[row], share);
                }
            }
            return heights;
        }

        // Hands out height the grid was given beyond what it needs, as on a short page. Rows of
        // square tiles take it, or every row if all are slim.
        private static void spread (int[] rows, Module[] tiles, Placement[] places, int extra) {
            if (extra <= 0 || rows.length == 0) {
                return;
            }
            var takes = new bool[rows.length];
            int count = 0;
            for (int i = 0; i < tiles.length; i++) {
                if (!tiles[i].slim && !takes[places[i].row]) {
                    takes[places[i].row] = true;
                    count++;
                }
            }
            for (int row = 0; row < rows.length; row++) {
                if (count == 0 || takes[row]) {
                    int share = extra / (count == 0 ? rows.length - row : count);
                    rows[row] += share;
                    extra -= share;
                    count = int.max (0, count - 1);
                }
            }
        }

        // The height of some rows and the gaps between them.
        private int extent (int[] rows, int first, int count) {
            int total = 0;
            for (int row = first; row < first + count; row++) {
                total += rows[row];
            }
            return total + int.max (0, count - 1) * gap;
        }
    }
}
