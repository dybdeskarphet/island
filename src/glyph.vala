// A symbol from a font, centred by what is drawn. Icon fonts often draw wider than the room a
// symbol claims, so a label would put it off centre and let it be cut off.
namespace Island {
    public class Glyph : Gtk.Widget {
        private string symbol = "";

        public string text {
            get { return symbol; }
            set {
                if (symbol != value) {
                    symbol = value;
                    queue_resize ();
                }
            }
        }

        public override void measure (Gtk.Orientation orientation, int for_size, out int minimum,
            out int natural, out int minimum_baseline, out int natural_baseline) {
            // Ink is what gets drawn, logical the room the font asks for.
            Pango.Rectangle ink, logical;
            create_pango_layout (symbol).get_pixel_extents (out ink, out logical);
            minimum = orientation == Gtk.Orientation.HORIZONTAL
                ? int.max (ink.width, logical.width)
                : int.max (ink.height, logical.height);
            natural = minimum;
            minimum_baseline = -1;
            natural_baseline = -1;
        }

        public override void snapshot (Gtk.Snapshot snapshot) {
            var layout = create_pango_layout (symbol);
            Pango.Rectangle ink, logical;
            layout.get_pixel_extents (out ink, out logical);
            Graphene.Point corner = {};
            corner.init ((get_width () - ink.width) / 2.0f - ink.x,
                (get_height () - ink.height) / 2.0f - ink.y);
            snapshot.save ();
            snapshot.translate (corner);
            snapshot.append_layout (layout, get_color ());
            snapshot.restore ();
        }
    }
}
