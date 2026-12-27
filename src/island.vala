// The layer-shell window with the pill that grows and shrinks.
namespace Island {
    public class IslandWindow : Gtk.ApplicationWindow {
        private const int TOP_MARGIN = 6;
        private const int IDLE_WIDTH = 110;
        private const int IDLE_HEIGHT = 30;
        private const int EXPANDED_WIDTH = 360;
        private const int EXPANDED_HEIGHT = 130;
        // The window never resizes, so it needs spare room for the spring's overshoot.
        private const int OVERSHOOT = 30;

        private Spring width = new Spring (IDLE_WIDTH);
        private Spring height = new Spring (IDLE_HEIGHT);
        private Gtk.Overlay pill = new Gtk.Overlay ();
        private Gtk.Widget idle_content;
        private Gtk.Widget expanded_content;
        private bool expanded = false;
        private uint tick_id = 0;
        private int64 last_frame_time = 0;

        public IslandWindow (Gtk.Application application) {
            Object (application: application);
        }

        construct {
            add_css_class ("island");
            set_default_size (EXPANDED_WIDTH + OVERSHOOT, EXPANDED_HEIGHT + OVERSHOOT);
            setup_layer_shell ();
            build_pill ();
            connect_input ();
            apply_size ();
        }

        public void toggle () {
            set_expanded (!expanded);
        }

        private void setup_layer_shell () {
            GtkLayerShell.init_for_window (this);
            GtkLayerShell.set_namespace (this, "island");
            GtkLayerShell.set_layer (this, GtkLayerShell.Layer.TOP);
            GtkLayerShell.set_anchor (this, GtkLayerShell.Edge.TOP, true);
            GtkLayerShell.set_margin (this, GtkLayerShell.Edge.TOP, TOP_MARGIN);
            // Only the idle pill pushes windows down; the rest of the surface overlaps them.
            GtkLayerShell.set_exclusive_zone (this, IDLE_HEIGHT);
            GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.ON_DEMAND);
        }

        private void build_pill () {
            idle_content = new ClockModule ("%H:%M", "clock");

            var details = new Gtk.Box (Gtk.Orientation.VERTICAL, 4);
            details.valign = Gtk.Align.CENTER;
            details.append (new ClockModule ("%H:%M", "clock-large"));
            details.append (new ClockModule ("%A %e %B", "date"));
            expanded_content = details;

            // Overlay children don't affect the pill's size, so only the springs decide it.
            pill.child = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            pill.add_overlay (idle_content);
            pill.add_overlay (expanded_content);
            pill.overflow = Gtk.Overflow.HIDDEN;
            pill.halign = Gtk.Align.CENTER;
            pill.valign = Gtk.Align.START;
            pill.add_css_class ("pill");
            child = pill;
        }

        private void connect_input () {
            var click = new Gtk.GestureClick ();
            click.released.connect (() => toggle ());
            pill.add_controller (click);

            var keys = new Gtk.EventControllerKey ();
            keys.key_pressed.connect ((key) => {
                if (key != Gdk.Key.Escape) {
                    return false;
                }
                set_expanded (false);
                return true;
            });
            ((Gtk.Widget) this).add_controller (keys);

            // Focus moving to another window means the user clicked elsewhere.
            notify["is-active"].connect (() => {
                if (!is_active) {
                    set_expanded (false);
                }
            });

            map.connect (() => {
                get_surface ().layout.connect_after (() => update_input_region ());
            });
        }

        private void set_expanded (bool value) {
            if (expanded == value) {
                return;
            }
            expanded = value;
            width.target = expanded ? EXPANDED_WIDTH : IDLE_WIDTH;
            height.target = expanded ? EXPANDED_HEIGHT : IDLE_HEIGHT;

            // Dropping keyboard interest makes niri hand focus back to the previous window.
            GtkLayerShell.set_keyboard_mode (this, expanded
                ? GtkLayerShell.KeyboardMode.ON_DEMAND
                : GtkLayerShell.KeyboardMode.NONE);
            start_animation ();
        }

        private void start_animation () {
            if (tick_id != 0) {
                return;
            }
            last_frame_time = 0;
            tick_id = add_tick_callback (on_frame);
        }

        private bool on_frame (Gtk.Widget widget, Gdk.FrameClock clock) {
            int64 now = clock.get_frame_time ();
            if (last_frame_time != 0) {
                double seconds = (now - last_frame_time) / (double) TimeSpan.SECOND;
                width.advance (seconds);
                height.advance (seconds);
            }
            last_frame_time = now;
            apply_size ();

            if (!width.at_rest || !height.at_rest) {
                return Source.CONTINUE;
            }
            tick_id = 0;
            if (!expanded) {
                GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.ON_DEMAND);
            }
            return Source.REMOVE;
        }

        private void apply_size () {
            pill.set_size_request ((int) Math.round (width.value), (int) Math.round (height.value));

            // 0 when idle, 1 when expanded. Contents fade in during the second half.
            double progress = (height.value - IDLE_HEIGHT) / (EXPANDED_HEIGHT - IDLE_HEIGHT);
            idle_content.opacity = (1 - progress * 2).clamp (0, 1);
            expanded_content.opacity = (progress * 2 - 1).clamp (0, 1);
        }

        // Lets clicks on the transparent part of the surface reach the windows below.
        private void update_input_region () {
            int pill_width = (int) Math.round (width.value);
            Cairo.RectangleInt bounds = {
                (get_width () - pill_width) / 2,
                0,
                pill_width,
                (int) Math.round (height.value)
            };
            get_surface ().set_input_region (new Cairo.Region.rectangle (bounds));
        }
    }
}
