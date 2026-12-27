// Keeps what is inside from growing wider than a limit, so that long text ellipsizes.
namespace Island {
    public class Clamp : Gtk.Widget {
        private Gtk.Widget child;
        private int limit;

        public Clamp (Gtk.Widget child, int limit) {
            this.child = child;
            this.limit = limit;
            add_css_class ("clamp");
            child.set_parent (this);
        }

        public override void dispose () {
            child.unparent ();
            base.dispose ();
        }

        // Wrapped text is taller when narrower, so height depends on width.
        public override Gtk.SizeRequestMode get_request_mode () {
            return Gtk.SizeRequestMode.HEIGHT_FOR_WIDTH;
        }

        public override void measure (Gtk.Orientation orientation, int for_size, out int minimum,
            out int natural, out int minimum_baseline, out int natural_baseline) {
            bool across = orientation == Gtk.Orientation.HORIZONTAL;
            int size = across || for_size < 0 ? for_size : int.min (for_size, limit);
            child.measure (orientation, size, out minimum, out natural, null, null);
            if (across) {
                natural = int.max (minimum, int.min (natural, limit));
            }
            minimum_baseline = -1;
            natural_baseline = -1;
        }

        public override void size_allocate (int width, int height, int baseline) {
            var area = Gtk.Allocation () {
                width = int.min (width, limit),
                height = height
            };
            area.x = (width - area.width) / 2;
            child.allocate_size (area, -1);
        }
    }
}
