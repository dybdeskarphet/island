// The visible pill: its two contents, how big each state is, and the animation between them.
namespace Island {
    public enum State {
        HIDDEN,
        IDLE,
        EXPANDED
    }

    public class Pill : Object {
        private const int IDLE_MIN_WIDTH = 80;
        private const int EXPANDED_MIN_WIDTH = 360;
        private const int EXPANDED_MIN_HEIGHT = 100;
        public const int IDLE_HEIGHT = 30;

        // Emitted when an animation has come to rest.
        public signal void settled ();

        public Gtk.Overlay widget { get; private set; default = new Gtk.Overlay (); }
        public Gtk.Box idle_content { get; private set; }
        public Gtk.Box expanded_content { get; private set; }
        public State state { get; private set; }
        public int idle_width { get; private set; }
        public int expanded_width { get; private set; }
        public int expanded_height { get; private set; }

        private int margin_top;
        private Spring width;
        private Spring height;
        private uint tick_id = 0;
        private int64 last_frame_time = 0;

        public Pill (Config config, State initial) {
            margin_top = config.margin_top;
            state = initial;
            width = new Spring (config.stiffness, config.damping);
            height = new Spring (config.stiffness, config.damping);
            idle_content = content_box (Gtk.Orientation.HORIZONTAL, 10, "idle");
            expanded_content = content_box (Gtk.Orientation.VERTICAL, 6, "expanded");

            // Overlay children don't affect the pill's size, so only the springs decide it.
            widget.child = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            widget.add_overlay (idle_content);
            widget.add_overlay (expanded_content);
            widget.overflow = Gtk.Overflow.HIDDEN;
            widget.halign = Gtk.Align.CENTER;
            widget.valign = Gtk.Align.START;
            widget.add_css_class ("pill");
        }

        public int current_width {
            get { return int.max (0, (int) Math.round (width.value)); }
        }

        public int current_height {
            get { return int.max (0, (int) Math.round (height.value)); }
        }

        public void change_state (State next) {
            state = next;
            retarget ();
        }

        // Finds out how big the pill has to be for what is in it now.
        public void measure () {
            int natural_width, natural_height;
            idle_content.measure (
                Gtk.Orientation.HORIZONTAL, -1, null, out natural_width, null, null);
            idle_width = int.max (natural_width, IDLE_MIN_WIDTH);

            expanded_content.measure (
                Gtk.Orientation.HORIZONTAL, -1, null, out natural_width, null, null);
            expanded_width = int.max (natural_width, EXPANDED_MIN_WIDTH);
            expanded_content.measure (
                Gtk.Orientation.VERTICAL, -1, null, out natural_height, null, null);
            expanded_height = int.max (natural_height, EXPANDED_MIN_HEIGHT);
            retarget ();
        }

        // Shows the current state at once, for a pill that isn't on screen yet.
        public void snap () {
            width.snap (width.target);
            height.snap (height.target);
            apply ();
        }

        private static Gtk.Box content_box (Gtk.Orientation orientation, int spacing,
            string css_class) {
            var box = new Gtk.Box (orientation, spacing);
            box.halign = Gtk.Align.CENTER;
            box.valign = Gtk.Align.CENTER;
            box.add_css_class (css_class);
            return box;
        }

        private void retarget () {
            width.target = state == State.EXPANDED ? expanded_width : idle_width;
            switch (state) {
                case State.HIDDEN:
                    height.target = 0;
                    break;
                case State.IDLE:
                    height.target = IDLE_HEIGHT;
                    break;
                case State.EXPANDED:
                    height.target = expanded_height;
                    break;
            }
            if (tick_id == 0 && (!width.at_rest || !height.at_rest)) {
                last_frame_time = 0;
                tick_id = widget.add_tick_callback (on_frame);
            }
        }

        private bool on_frame (Gtk.Widget target, Gdk.FrameClock clock) {
            int64 now = clock.get_frame_time ();
            if (last_frame_time != 0) {
                double seconds = (now - last_frame_time) / (double) TimeSpan.SECOND;
                width.advance (seconds);
                height.advance (seconds);
            }
            last_frame_time = now;
            apply ();

            if (!width.at_rest || !height.at_rest) {
                return Source.CONTINUE;
            }
            tick_id = 0;
            settled ();
            return Source.REMOVE;
        }

        private void apply () {
            widget.set_size_request (current_width, current_height);

            // 0 when hidden, 1 from the idle size upwards.
            double shown = (height.value / IDLE_HEIGHT).clamp (0, 1);
            widget.opacity = shown;
            widget.margin_top = (int) Math.round (margin_top * shown);

            // 0 when idle, 1 when expanded. Contents fade in during the second half.
            double range = double.max (1, expanded_height - IDLE_HEIGHT);
            double progress = (height.value - IDLE_HEIGHT) / range;
            idle_content.opacity = (1 - progress * 2).clamp (0, 1);
            expanded_content.opacity = (progress * 2 - 1).clamp (0, 1);
        }
    }
}
