// A thick pill that fills up, with an icon on it and no handle.
namespace Island {
    public class PillSlider : Gtk.Widget {
        // Emitted when the user moves it, not when set_fraction does.
        public signal void moved (double fraction);

        // How far one notch of the scroll wheel moves, as a fraction of the whole.
        public double scroll_step = 0.05;
        public Icon icon { get; private set; default = new Icon (); }

        private Gtk.Box fill = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private bool vertical;
        private double fraction = 0;
        private double drag_start = 0;

        public PillSlider (bool vertical) {
            this.vertical = vertical;
            add_css_class ("pill-slider");
            overflow = Gtk.Overflow.HIDDEN;
            fill.add_css_class ("fill");
            fill.set_parent (this);
            icon.set_parent (this);

            var drag = new Gtk.GestureDrag ();
            drag.drag_begin.connect (on_drag_begin);
            drag.drag_update.connect (on_drag_update);
            add_controller (drag);

            var scroll = new Gtk.EventControllerScroll (Gtk.EventControllerScrollFlags.VERTICAL);
            scroll.scroll.connect (on_scroll);
            add_controller (scroll);
        }

        public override void dispose () {
            fill.unparent ();
            icon.unparent ();
            base.dispose ();
        }

        public void set_fraction (double value) {
            fraction = value.clamp (0, 1);
            queue_allocate ();
        }

        public override void measure (Gtk.Orientation orientation, int for_size, out int minimum,
            out int natural, out int minimum_baseline, out int natural_baseline) {
            // style.css sets the thickness; the grid sets the length.
            fill.measure (orientation, -1, out minimum, null, null, null);
            int other;
            icon.measure (orientation, -1, out other, null, null, null);
            minimum = int.max (minimum, other);
            natural = minimum;
            minimum_baseline = -1;
            natural_baseline = -1;
        }

        public override void size_allocate (int width, int height, int baseline) {
            // The fill is never shorter than the pill is thick, so the icon always sits on it.
            int thickness = vertical ? width : height;
            int length = vertical ? height : width;
            int filled = thickness + (int) Math.round ((length - thickness) * fraction);
            var area = Gtk.Allocation () {
                x = 0,
                y = vertical ? height - filled : 0,
                width = vertical ? width : filled,
                height = vertical ? filled : height
            };
            fill.allocate_size (area, -1);
            area.y = vertical ? height - thickness : 0;
            area.width = thickness;
            area.height = thickness;
            icon.allocate_size (area, -1);
        }

        private void on_drag_begin (Gtk.GestureDrag drag, double x, double y) {
            // Keeps the island from treating the drag as a click on itself.
            drag.set_state (Gtk.EventSequenceState.CLAIMED);
            drag_start = vertical ? y : x;
            move_to (drag_start);
        }

        private void on_drag_update (Gtk.GestureDrag drag, double x, double y) {
            move_to (drag_start + (vertical ? y : x));
        }

        private void move_to (double position) {
            int thickness = vertical ? get_width () : get_height ();
            int length = vertical ? get_height () : get_width ();
            if (length <= thickness) {
                return;
            }
            double from_start = vertical ? length - position : position;
            change ((from_start - thickness / 2.0) / (length - thickness));
        }

        private bool on_scroll (double dx, double dy) {
            change (fraction - dy.clamp (-1, 1) * scroll_step);
            return true;
        }

        private void change (double value) {
            set_fraction (value);
            moved (fraction);
        }
    }
}
