// Base class of everything that can be placed in the island, and the factory for them.
namespace Island {
    public abstract class Module : Gtk.Box {
        // Emitted when the module may now need more or less room.
        public signal void content_changed ();

        private Settings? events = null;
        private bool is_shown = false;

        construct {
            add_css_class ("module");
            notify["root"].connect (() => {
                if (root != null) {
                    attach ();
                } else {
                    detach ();
                }
            });
        }

        // Whether the view holding this module is on screen. Work that only feeds the eye
        // should stop while it isn't.
        public bool shown {
            get { return is_shown; }
            set {
                if (is_shown != value) {
                    is_shown = value;
                    shown_changed ();
                }
            }
        }

        public static Module? create (string name, Services services, string output) {
            var settings = services.config.modules.lookup (name);
            var module = create_builtin (name, settings, services.niri, output);
            if (module == null) {
                if (settings == null || !settings.has ("type")) {
                    warning ("config: unknown module \"%s\"", name);
                    return null;
                }
                module = CustomModule.create_custom (name, settings, services);
            }
            if (module != null) {
                module.add_css_class (name);
                module.apply_common (settings);
            }
            return module;
        }

        // Extra CSS classes and the click and scroll commands, which any module can have.
        public void apply_common (Settings? settings) {
            if (settings == null) {
                return;
            }
            foreach (unowned string css_class in settings.classes ()) {
                add_css_class (css_class);
            }
            events = settings;

            if (settings.has ("on-click") && !handles_click) {
                add_click (Gdk.BUTTON_PRIMARY).released.connect (on_left_click);
            }
            if (settings.has ("on-right-click")) {
                add_click (Gdk.BUTTON_SECONDARY).released.connect (on_right_click);
            }
            if (settings.has ("on-scroll-up") || settings.has ("on-scroll-down")) {
                var scroll = new Gtk.EventControllerScroll (
                    Gtk.EventControllerScrollFlags.VERTICAL
                        | Gtk.EventControllerScrollFlags.DISCRETE);
                scroll.scroll.connect (on_scroll);
                add_controller (scroll);
            }
        }

        // Called when the module enters a window, and again when it leaves. Undo in detach
        // whatever attach started, because timers and services outlive the widget.
        protected virtual void attach () {}

        protected virtual void detach () {}

        protected virtual void shown_changed () {}

        // True for widgets such as buttons, which run on-click themselves.
        protected virtual bool handles_click {
            get { return false; }
        }

        // Reads the state again after one of the user's commands has changed something.
        protected virtual void refresh () {}

        protected void run_action (string line) {
            if (line != "") {
                Command.act.begin (line, (source, result) => refresh ());
            }
        }

        private Gtk.GestureClick add_click (uint button) {
            var click = new Gtk.GestureClick ();
            click.button = button;
            // Claiming the click keeps the pill from reacting to it too.
            click.pressed.connect ((gesture, presses, x, y) => {
                gesture.set_state (Gtk.EventSequenceState.CLAIMED);
            });
            add_controller (click);
            return click;
        }

        private void on_left_click () {
            run_action (events.text ("on-click"));
        }

        private void on_right_click () {
            run_action (events.text ("on-right-click"));
        }

        private bool on_scroll (double dx, double dy) {
            run_action (events.text (dy < 0 ? "on-scroll-up" : "on-scroll-down"));
            return true;
        }

        private static Module? create_builtin (string name, Settings? settings, Niri niri,
            string output) {
            switch (name) {
                case "clock":
                    return new ClockModule (format_of (settings, "%H:%M"));
                case "date":
                    return new ClockModule (format_of (settings, "%A %e %B"));
                case "workspaces":
                    return new WorkspacesModule (niri, output);
                case "title":
                    return new TitleModule (niri, output);
                default:
                    return null;
            }
        }

        private static string format_of (Settings? settings, string fallback) {
            return settings != null ? settings.text ("format", fallback) : fallback;
        }
    }
}
