// The visible pill: its two contents, how big each state is, and the animation between them.
namespace Island {
    public enum State {
        HIDDEN,
        IDLE,
        EXPANDED
    }

    public class Pill : Object {
        // Emitted when an animation has come to rest.
        public signal void settled ();

        public Gtk.Overlay widget { get; private set; default = new Gtk.Overlay (); }
        public Gtk.Box idle_content { get; private set; }
        public Gtk.Box expanded_content { get; private set; }
        public State state { get; private set; }
        // All four come from the content and the CSS around it.
        public int idle_width { get; private set; }
        public int idle_height { get; private set; default = 1; }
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
            idle_content = content_box (Gtk.Orientation.HORIZONTAL, "idle");
            expanded_content = content_box (Gtk.Orientation.VERTICAL, "expanded");

            // Overlay children don't affect the pill's size, so only the springs decide it.
            widget.child = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            widget.add_overlay (idle_content);
            widget.add_overlay (expanded_content);
            widget.overflow = Gtk.Overflow.HIDDEN;
            widget.halign = Gtk.Align.CENTER;
            widget.valign = Gtk.Align.START;
            widget.add_css_class ("pill");
        }

        // Put on the window, so style.css can treat each state differently.
        public string state_class {
            get {
                switch (state) {
                    case State.HIDDEN:
                        return "is-hidden";
                    case State.EXPANDED:
                        return "is-expanded";
                    default:
                        return "is-idle";
                }
            }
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
            natural_size (idle_content, out natural_width, out natural_height);
            idle_width = natural_width;
            idle_height = int.max (1, natural_height);
            natural_size (expanded_content, out natural_width, out natural_height);
            expanded_width = natural_width;
            expanded_height = natural_height;
            retarget ();
        }

        // Shows the current state at once, for a pill that isn't on screen yet.
        public void snap () {
            width.snap (width.target);
            height.snap (height.target);
            apply ();
        }

        private static void natural_size (Gtk.Widget widget, out int width, out int height) {
            widget.measure (Gtk.Orientation.HORIZONTAL, -1, null, out width, null, null);
            widget.measure (Gtk.Orientation.VERTICAL, -1, null, out height, null, null);
        }

        private static Gtk.Box content_box (Gtk.Orientation orientation, string css_class) {
            var box = new Gtk.Box (orientation, 0);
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
                    height.target = idle_height;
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
            double shown = (height.value / idle_height).clamp (0, 1);
            widget.opacity = shown;
            widget.margin_top = (int) Math.round (margin_top * shown);

            // 0 when idle, 1 when expanded. Contents fade in during the second half.
            double range = double.max (1, expanded_height - idle_height);
            double progress = (height.value - idle_height) / range;
            idle_content.opacity = (1 - progress * 2).clamp (0, 1);
            expanded_content.opacity = (progress * 2 - 1).clamp (0, 1);
        }
    }
}
