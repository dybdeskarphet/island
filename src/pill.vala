// The visible pill: its contents, how big each state is, and the animation between them.
namespace Island {
    public enum State {
        HIDDEN,
        IDLE,
        ACTIVITY,
        EXPANDED
    }

    public class Pill : Object {
        // Emitted when an animation has come to rest.
        public signal void settled ();

        public Gtk.Overlay widget { get; private set; default = new Gtk.Overlay (); }
        public Gtk.Box idle_content { get; private set; }
        public Gtk.Box activity_content { get; private set; }
        public Gtk.Box expanded_content { get; private set; }
        public State state { get; private set; }
        // All of these come from the content and the CSS around it.
        public int idle_width { get; private set; }
        public int idle_height { get; private set; default = 1; }
        public int activity_width { get; private set; }
        public int activity_height { get; private set; }
        public int expanded_width { get; private set; }
        public int expanded_height { get; private set; }

        // The banners, grid and pages of the open island, which scroll when it gets too tall.
        public Gtk.Box expanded_body { get; private set; }

        private Gtk.ScrolledWindow scroller = new Gtk.ScrolledWindow ();
        // How tall the open island's insides may be.
        private int room = -1;
        private int margin_top;
        private Spring width;
        private Spring height;
        private Crossfade fade;
        private uint tick_id = 0;
        private int64 last_frame_time = 0;

        public Pill (Config config, State initial) {
            margin_top = config.margin_top;
            state = initial;
            width = new Spring (config.stiffness, config.damping);
            height = new Spring (config.stiffness, config.damping);
            idle_content = content_box (Gtk.Orientation.HORIZONTAL, "idle");
            activity_content = content_box (Gtk.Orientation.HORIZONTAL, "activity");
            expanded_content = content_box (Gtk.Orientation.VERTICAL, "expanded");
            // A page that is shorter or taller than the last must not slide while the pill moves.
            expanded_content.valign = Gtk.Align.START;
            expanded_body = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            expanded_body.add_css_class ("body");
            scroller.hscrollbar_policy = Gtk.PolicyType.NEVER;
            scroller.propagate_natural_width = true;
            scroller.propagate_natural_height = true;
            scroller.child = expanded_body;
            expanded_content.append (scroller);
            fade = new Crossfade ({ idle_content, activity_content, expanded_content });

            // Overlay children don't affect the pill's size, so only the springs decide it.
            widget.child = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            widget.add_overlay (idle_content);
            widget.add_overlay (activity_content);
            widget.add_overlay (expanded_content);
            widget.overflow = Gtk.Overflow.HIDDEN;
            widget.halign = Gtk.Align.CENTER;
            widget.valign = Gtk.Align.START;
            widget.add_css_class ("pill");
            widget.get_child_position.connect (place);
        }

        // Put on the window, so style.css can treat each state differently.
        public string state_class {
            get {
                switch (state) {
                    case State.HIDDEN:
                        return "is-hidden";
                    case State.ACTIVITY:
                        return "is-activity";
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
            fade.start (content (), width.value, height.value);
            retarget ();
            apply ();
        }

        // Finds out how big the pill has to be for what is in it now.
        public void measure () {
            int natural_width, natural_height;
            natural_size (idle_content, out natural_width, out natural_height);
            idle_width = natural_width;
            idle_height = int.max (1, natural_height);
            natural_size (activity_content, out natural_width, out natural_height);
            activity_width = int.max (natural_width, idle_width);
            activity_height = int.max (natural_height, idle_height);
            limit_body ();
            natural_size (expanded_content, out natural_width, out natural_height);
            expanded_width = natural_width;
            expanded_height = natural_height;
            retarget ();
        }

        // How tall the body may be before it scrolls, which depends on the screen.
        public void limit_height (int pixels) {
            room = pixels;
        }

        public void scroll_to_top () {
            scroller.vadjustment.value = 0;
        }

        // What sits under the body, such as a popup, takes its room from it.
        private void limit_body () {
            int left = room;
            for (var child = scroller.get_next_sibling (); child != null;
                child = child.get_next_sibling ()) {
                if (child.visible) {
                    int height;
                    child.measure (Gtk.Orientation.VERTICAL, -1, null, out height, null, null);
                    left -= height;
                }
            }
            scroller.max_content_height = int.max (1, left);
        }

        // A running tick callback holds the pill, and the pill holds its widget.
        public void stop () {
            if (tick_id != 0) {
                widget.remove_tick_callback (tick_id);
                tick_id = 0;
            }
        }

        // Shows the current state at once, for a pill that isn't on screen yet.
        public void snap () {
            width.snap (width.target);
            height.snap (height.target);
            fade.finish (content ());
            apply ();
        }

        private unowned Gtk.Box content () {
            switch (state) {
                case State.ACTIVITY:
                    return activity_content;
                case State.EXPANDED:
                    return expanded_content;
                default:
                    return idle_content;
            }
        }

        // The contents keep their own size while the pill moves, and its edges cut off the rest.
        // Left to the overlay they are squeezed into it, where a label wraps and the scroller
        // thinks it has something to scroll.
        private bool place (Gtk.Widget incoming, out Gdk.Rectangle area) {
            int natural_width, natural_height;
            natural_size (incoming, out natural_width, out natural_height);
            // The open island hangs from the top, so a page doesn't slide as the pill grows.
            int top = incoming.valign == Gtk.Align.START
                ? 0 : (widget.get_height () - natural_height) / 2;
            area = { (widget.get_width () - natural_width) / 2, top,
                natural_width, natural_height };
            return true;
        }

        private static void natural_size (Gtk.Widget widget, out int width, out int height) {
            widget.measure (Gtk.Orientation.HORIZONTAL, -1, null, out width, null, null);
            widget.measure (Gtk.Orientation.VERTICAL, width, null, out height, null, null);
        }

        private static Gtk.Box content_box (Gtk.Orientation orientation, string css_class) {
            var box = new Gtk.Box (orientation, 0);
            box.halign = Gtk.Align.CENTER;
            box.valign = Gtk.Align.CENTER;
            box.add_css_class (css_class);
            return box;
        }

        private void retarget () {
            switch (state) {
                case State.HIDDEN:
                    width.target = idle_width;
                    height.target = 0;
                    break;
                case State.IDLE:
                    width.target = idle_width;
                    height.target = idle_height;
                    break;
                case State.ACTIVITY:
                    width.target = activity_width;
                    height.target = activity_height;
                    break;
                case State.EXPANDED:
                    width.target = expanded_width;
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

            double remaining = Math.fabs (width.target - width.value)
                + Math.fabs (height.target - height.value);
            fade.update (content (), remaining, width.target, height.target);
        }
    }
}
