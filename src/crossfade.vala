// Swaps the pill's contents while it changes size: the old fades out, then the new fades in.
namespace Island {
    public class Crossfade : Object {
        private Gtk.Widget[] contents;
        private double[] initial;
        private double from_width = 0;
        private double from_height = 0;
        private double progress = 1;

        public Crossfade (Gtk.Widget[] contents) {
            this.contents = contents;
            initial = new double[contents.length];
        }

        public void start (Gtk.Widget incoming, double width, double height) {
            for (int i = 0; i < contents.length; i++) {
                initial[i] = contents[i].opacity;
                // Invisible content must not catch clicks meant for what is shown.
                contents[i].can_target = contents[i] == incoming;
            }
            from_width = width;
            from_height = height;
            progress = 0;
        }

        public void finish (Gtk.Widget incoming) {
            progress = 1;
            foreach (unowned Gtk.Widget content in contents) {
                content.can_target = content == incoming;
                content.opacity = content == incoming ? 1 : 0;
            }
        }

        // "remaining" is how far the size still is from its target.
        public void update (Gtk.Widget incoming, double remaining, double width, double height) {
            double total = Math.fabs (width - from_width) + Math.fabs (height - from_height);
            double travelled = total < 1 ? 1 : (1 - remaining / total).clamp (0, 1);
            // The spring overshoots, and that must not make the contents flicker.
            progress = double.max (progress, travelled);

            for (int i = 0; i < contents.length; i++) {
                if (contents[i] == incoming) {
                    contents[i].opacity = double.max (initial[i], (progress * 2 - 1).clamp (0, 1));
                } else {
                    contents[i].opacity = initial[i] * (1 - progress * 2).clamp (0, 1);
                }
            }
        }
    }
}
