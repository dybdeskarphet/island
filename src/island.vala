// The layer-shell window of one monitor: where it sits, its state and what input it takes.
namespace Island {
    public class IslandWindow : Gtk.ApplicationWindow {
        // Spare room around the biggest pill for the spring's overshoot.
        private const int OVERSHOOT = 30;
        // niri focuses a new on-demand surface, so keyboard interest waits until it is shown.
        private const int FOCUS_DELAY_MS = 300;

        public string output { get; private set; }

        private Config config;
        private Niri niri;
        private Pill pill;
        private Contents contents;
        private Activity activity;
        private AutoHide? auto_hide = null;
        private ulong focus_handler = 0;

        public IslandWindow (Gtk.Application application, Services services, Gdk.Monitor monitor) {
            Object (application: application);
            config = services.config;
            niri = services.niri;
            output = monitor.connector ?? "";
            pill = new Pill (config, config.auto_hide ? State.HIDDEN : State.IDLE);

            add_css_class ("island");
            add_css_class (pill.state_class);
            setup_layer_shell (monitor);
            child = pill.widget;
            contents = new Contents (pill, services, output);
            contents.changed.connect (fit);
            connect_activity (services.alerts);
            connect_input ();
            connect_focus ();
            fit ();
            pill.snap ();
            contents.show_for (pill.state);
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
                change_state (State.EXPANDED);
            }
        }

        // Cuts every tie to longer-lived objects, then destroys the window.
        public void teardown () {
            niri.disconnect (focus_handler);
            activity.close ();
            if (auto_hide != null) {
                auto_hide.close ();
            }
            // Unparenting the pill makes every module detach.
            child = null;
            destroy ();
        }

        public void popup (Alert alert) {
            bool unwanted = pill.state == State.HIDDEN && !alert.show_when_hidden;
            if (pill.state == State.EXPANDED || unwanted) {
                return;
            }
            activity.show (alert);
            pill.measure ();
            change_state (State.ACTIVITY);
            fit ();
        }

        // Back to the idle pill, which auto-hide may then put away.
        private void rest () {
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
            activity = new Activity (pill, alerts);
            activity.changed.connect (fit);
            activity.finished.connect (() => {
                if (pill.state == State.ACTIVITY) {
                    rest ();
                }
            });
        }

        // Sizes the pill to its content, and the surface to the biggest pill.
        private void fit () {
            pill.measure ();
            if (!config.auto_hide) {
                GtkLayerShell.set_exclusive_zone (this, config.margin_top + pill.idle_height);
            }
            int widest = int.max (pill.expanded_width, pill.activity_width);
            set_default_size (
                int.max (widest, pill.idle_width) + OVERSHOOT,
                config.margin_top + int.max (pill.expanded_height, pill.activity_height)
                    + OVERSHOOT);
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
                toggle ();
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

            map.connect (() => {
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

        private void collapse () {
            if (pill.state == State.EXPANDED) {
                toggle ();
            }
        }

        private void connect_auto_hide () {
            auto_hide = new AutoHide (this, config.hide_delay_ms);
            auto_hide.reveal.connect (() => {
                if (pill.state == State.HIDDEN) {
                    change_state (State.IDLE);
                }
            });
            auto_hide.conceal.connect (() => {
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
            }
            remove_css_class (pill.state_class);
            pill.change_state (next);
            add_css_class (pill.state_class);
            contents.show_for (pill.state);
            update_input_region ();
        }

        // Lets clicks on the transparent part of the surface reach the windows below.
        private void update_input_region () {
            var surface = get_surface ();
            if (surface == null) {
                return;
            }

            Cairo.RectangleInt bounds = {};
            if (pill.state == State.HIDDEN) {
                bounds.width = config.hotspot_width > 0 ? config.hotspot_width : pill.idle_width;
                bounds.height = config.hotspot_height;
            } else {
                int gap = pill.widget.margin_top;
                bounds.width = pill.current_width;
                // With auto-hide the gap above the pill counts too, or the pointer would "leave".
                bounds.y = config.auto_hide ? 0 : gap;
                bounds.height = gap - bounds.y + pill.current_height;
            }
            bounds.x = (get_width () - bounds.width) / 2;
            surface.set_input_region (new Cairo.Region.rectangle (bounds));
        }
    }
}
