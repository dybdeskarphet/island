// The layer-shell window of one monitor: where it sits, its state and what input it takes.
namespace Island {
    public class IslandWindow : Gtk.Window {
        // Spare room around the biggest pill for the spring's overshoot.
        private const int OVERSHOOT = 30;
        // niri focuses a new on-demand surface, so keyboard interest waits until it is shown.
        private const int FOCUS_DELAY_MS = 300;
        // Kept free under an open island that is as tall as the screen allows.
        private const int BELOW = 48;

        public string output { get; private set; }

        private Config config;
        private Niri niri;
        private Pill pill;
        private Contents contents;
        private Activity activity;
        private Hover? auto_hide = null;
        private Hover? auto_close = null;
        private int surface_height = 0;
        private ulong focus_handler = 0;

        private Blur? blur = null;
        private Gdk.Monitor screen;
        private ulong screen_handler = 0;

        public IslandWindow (Services services, Gdk.Monitor monitor) {
            config = services.config;
            niri = services.niri;
            output = monitor.connector ?? "";
            pill = new Pill (config, config.auto_hide ? State.HIDDEN : State.IDLE);
            screen = monitor;
            screen_handler = screen.notify["geometry"].connect (on_screen_changed);
            limit_height ();

            add_css_class ("island");
            add_css_class (pill.state_class);
            setup_layer_shell (monitor);
            child = pill.widget;
            contents = new Contents (pill, services, output);
            contents.changed.connect (fit);
            contents.page_requested.connect (show_page);
            contents.close_requested.connect (collapse);
            connect_activity (services.alerts);
            connect_input ();
            connect_focus ();
            fit ();
            pill.snap ();
            contents.show_for (pill.state);
        }

        private void on_screen_changed () {
            limit_height ();
            fit ();
        }

        // An island taller than its screen scrolls instead.
        private void limit_height () {
            int room = screen.get_geometry ().height - config.margin_top - BELOW;
            pill.limit_height (int.max (BELOW, room));
        }

        // GTK attaches no buffer to a window that draws nothing, and niri sends no pointer events
        // to such a surface. One all but invisible pixel keeps a hidden island's hotspot working.
        public override void snapshot (Gtk.Snapshot snapshot) {
            Gdk.RGBA faint = { 0, 0, 0, 0.01f };
            Graphene.Rect pixel = {};
            pixel.init (0, 0, 1, 1);
            snapshot.append_color (faint, pixel);
            base.snapshot (snapshot);
        }

        public void toggle () {
            if (pill.state == State.EXPANDED) {
                rest ();
            } else {
                activity.cancel ();
                activity.seen ();
                // It opens on the first page, wherever it was left.
                contents.reset ();
                change_state (State.EXPANDED);
            }
        }

        // Brings a hidden pill out without opening it, for auto-hide to put away again. An island
        // that is open, showing a popup or never hidden is left as it is.
        public void peek () {
            if (auto_hide == null
                || (pill.state != State.HIDDEN && pill.state != State.IDLE)) {
                return;
            }
            change_state (State.IDLE);
            auto_hide.schedule (config.show_ms);
        }

        // Cuts every tie to longer-lived objects, then destroys the window.
        public void teardown () {
            // Before its window goes.
            blur = null;
            niri.disconnect (focus_handler);
            screen.disconnect (screen_handler);
            activity.close ();
            if (auto_hide != null) {
                auto_hide.close ();
            }
            if (auto_close != null) {
                auto_close.close ();
            }
            // Unparenting the pill makes every module detach.
            child = null;
            destroy ();
            // Destroying takes the focus away, which can start the closing animation.
            pill.stop ();
        }

        // Opens the island on a module's page, or closes it if it is open already.
        public void open_page (string name) {
            if (pill.state == State.EXPANDED) {
                toggle ();
            } else {
                show_page ({ name });
            }
        }

        private void show_page (string[] names) {
            if (pill.state != State.EXPANDED) {
                toggle ();
            }
            contents.open (names);
            fit ();
        }

        public void popup (Alert alert) {
            if (pill.state == State.EXPANDED) {
                // Only what can be acted on: the open island already shows the rest.
                if (alert.provider != null) {
                    activity.show (alert, true);
                }
                return;
            }
            if (pill.state == State.HIDDEN && !alert.show_when_hidden) {
                return;
            }
            activity.show (alert);
            pill.measure ();
            change_state (State.ACTIVITY);
            fit ();
        }

        // Back to the idle pill, which auto-hide may then put away.
        private void rest () {
            if (pill.state == State.EXPANDED && activity.resume ()) {
                pill.measure ();
                change_state (State.ACTIVITY);
                fit ();
                return;
            }
            change_state (State.IDLE);
            if (auto_hide != null) {
                auto_hide.schedule ();
            }
        }

        private void setup_layer_shell (Gdk.Monitor monitor) {
            GtkLayerShell.init_for_window (this);
            GtkLayerShell.set_namespace (this, "island");
            GtkLayerShell.set_monitor (this, monitor);
            GtkLayerShell.set_layer (this, GtkLayerShell.Layer.TOP);
            GtkLayerShell.set_anchor (this, GtkLayerShell.Edge.TOP, true);
            // -1 ignores other bars' space, so a hidden island's hotspot is on the screen edge.
            // Otherwise fit () reserves room for the idle pill.
            GtkLayerShell.set_exclusive_zone (this, config.auto_hide ? -1 : 0);
            GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.NONE);
        }

        private void connect_activity (Alerts alerts) {
            activity = new Activity (pill, alerts, config);
            activity.changed.connect (fit);
            activity.acted.connect (release_focus);
            activity.finished.connect (() => {
                if (pill.state == State.ACTIVITY) {
                    rest ();
                }
            });
        }

        // Clicking a popup gave the island the keyboard, which belongs to the user's window.
        private void release_focus () {
            if (pill.state != State.ACTIVITY) {
                return;
            }
            GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.NONE);
            Timeout.add (FOCUS_DELAY_MS, () => {
                if (get_mapped () && pill.state != State.EXPANDED) {
                    GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.ON_DEMAND);
                }
                return Source.REMOVE;
            });
        }

        // Sizes the pill to its content, and the surface to the biggest pill.
        private void fit () {
            int before = pill.expanded_height;
            pill.measure ();
            bool open = pill.state == State.EXPANDED;
            if (open && pill.expanded_height < before && auto_close != null) {
                auto_close.excuse ();
            }
            if (!config.auto_hide) {
                GtkLayerShell.set_exclusive_zone (this, config.margin_top + pill.idle_height);
            }
            int widest = int.max (pill.expanded_width, pill.activity_width);
            int tallest = int.max (pill.expanded_height, pill.activity_height);
            // While open the surface only grows, or it would be resized on every frame of a
            // shrinking page. The input region and the blur still follow the pill.
            surface_height = open ? int.max (surface_height, tallest) : tallest;
            set_default_size (int.max (widest, pill.idle_width) + OVERSHOOT,
                config.margin_top + surface_height + OVERSHOOT);
        }

        private void connect_input () {
            var click = new Gtk.GestureClick ();
            // Only opens: clicks between the controls of an open island shouldn't close it.
            click.released.connect (() => {
                if (pill.state != State.EXPANDED) {
                    toggle ();
                }
            });
            pill.widget.add_controller (click);

            var keys = new Gtk.EventControllerKey ();
            keys.key_pressed.connect ((key) => {
                if (key != Gdk.Key.Escape || pill.state != State.EXPANDED) {
                    return false;
                }
                // From a page, Escape goes back first.
                if (!contents.back ()) {
                    toggle ();
                }
                return true;
            });
            ((Gtk.Widget) this).add_controller (keys);

            pill.settled.connect (() => {
                if (pill.state != State.EXPANDED) {
                    GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.ON_DEMAND);
                }
            });

            if (config.auto_hide) {
                connect_auto_hide ();
            }
            if (config.close_delay_ms > 0) {
                // Empty desktop takes no focus, so leaving the island has to be enough.
                auto_close = new Hover (this, config.close_delay_ms);
                auto_close.gone.connect (collapse_unless_typing);
            }

            map.connect (() => {
                if (config.blur) {
                    blur = Blur.open (get_surface ());
                }
                get_surface ().layout.connect_after (() => update_input_region ());
                Timeout.add (FOCUS_DELAY_MS, () => {
                    if (get_mapped ()) {
                        GtkLayerShell.set_keyboard_mode (
                            this, GtkLayerShell.KeyboardMode.ON_DEMAND);
                    }
                    return Source.REMOVE;
                });
            });
        }

        // An expanded island closes as soon as the user's focus goes somewhere else.
        private void connect_focus () {
            // Covers an island that has keyboard focus, which it gets by being clicked.
            notify["is-active"].connect (() => {
                if (!is_active) {
                    collapse ();
                }
            });

            // Covers one opened by a command, which never had focus to lose.
            focus_handler = niri.focus_moved.connect (collapse);
        }

        // Someone typing a password may well have pushed the pointer out of the way. A field
        // with nothing in it yet doesn't hold the island open.
        private void collapse_unless_typing () {
            var field = get_focus () as Gtk.Editable;
            if (field == null || field.text == "") {
                collapse ();
            }
        }

        private void collapse () {
            if (pill.state == State.EXPANDED) {
                toggle ();
            }
        }

        private void connect_auto_hide () {
            auto_hide = new Hover (this, config.hide_delay_ms);
            auto_hide.entered.connect (() => {
                if (pill.state == State.HIDDEN) {
                    change_state (State.IDLE);
                }
            });
            auto_hide.gone.connect (() => {
                if (pill.state == State.IDLE) {
                    change_state (State.HIDDEN);
                }
            });
            if (config.show_when_empty) {
                auto_hide.pin_when_empty (niri, output);
            }
        }

        private void change_state (State next) {
            if (pill.state == next) {
                return;
            }
            // Dropping keyboard interest makes niri hand focus back to the previous window.
            if (pill.state == State.EXPANDED) {
                GtkLayerShell.set_keyboard_mode (this, GtkLayerShell.KeyboardMode.NONE);
                activity.clear_inside ();
            }
            // A pointer that left before this has nothing to say about the island that opens now.
            if (next == State.EXPANDED && auto_close != null) {
                auto_close.cancel ();
            }
            remove_css_class (pill.state_class);
            pill.change_state (next);
            add_css_class (pill.state_class);
            contents.show_for (pill.state);
            update_input_region ();
        }

        private void update_input_region () {
            var surface = get_surface ();
            if (surface != null) {
                InputRegion.apply (surface, get_width (), pill, config);
            }
            update_blur ();
        }

        // The blur follows the pill as it is drawn, not the area that takes clicks.
        private void update_blur () {
            if (blur == null) {
                return;
            }
            int width = pill.current_width;
            blur.cover ((get_width () - width) / 2, pill.widget.margin_top, width,
                pill.current_height,
                pill.state == State.EXPANDED ? config.blur_corner_open : config.blur_corner);
        }
    }
}
