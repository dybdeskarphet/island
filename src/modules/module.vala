// Base class of everything that can be placed in the island, and the factory for them.
namespace Island {
    public abstract class Module : Gtk.Box {
        // A width that stands for the whole grid, whatever it is set to.
        public const int FULL_WIDTH = 100;

        // Emitted when the module may now need more or less room.
        public signal void content_changed ();
        // Emitted when a click should show a page with these modules.
        public signal void open_requested (string[] names);

        // How many cells of the grid the module covers in the open island.
        public int columns = 1;
        public int rows = 1;
        // As high as its content, not a whole cell.
        public bool slim = false;
        // Taller than wide by nature, so it must not be made wider.
        public bool upright = false;
        // Modules on the page a click opens.
        public string[] opens = {};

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
                if (settings == null) {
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

        // Makes a click show the page, unless the user has given the click a command.
        public void make_opener () {
            if (handles_click) {
                warning ("config: \"opens\" does nothing on a module with clicks of its own");
                return;
            }
            if (!has_action ("on-click")) {
                add_css_class ("clickable");
                add_click (Gdk.BUTTON_PRIMARY).released.connect (on_open);
            }
        }

        // Extra CSS classes and the click and scroll commands, which any module can have.
        public void apply_common (Settings? settings) {
            if (settings == null) {
                return;
            }
            foreach (unowned string css_class in settings.classes ()) {
                add_css_class (css_class);
            }
            if (settings.has ("opens")) {
                opens = settings.strings ("opens", {});
            }
            events = settings;

            if (has_action ("on-click") && !handles_click) {
                add_css_class ("clickable");
                add_click (Gdk.BUTTON_PRIMARY).released.connect (on_left_click);
            }
            if (has_action ("on-right-click")) {
                add_click (Gdk.BUTTON_SECONDARY).released.connect (on_right_click);
            }
            if (has_action ("on-scroll-up") || has_action ("on-scroll-down")) {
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

        // On a page that fits its content: room is the most height a long module should take.
        public virtual void fit_page (int room) {}

        // False until there is something to size a page by.
        public virtual bool ready {
            get { return true; }
        }

        // Takes only the height it needs, instead of whole grid cells.
        public virtual bool hugs {
            get { return false; }
        }

        // A part the module wants next to a page's back button, instead of inside itself.
        public virtual Gtk.Widget? take_header () {
            return null;
        }

        // True for modules whose insides take the clicks, such as lists and sliders.
        protected virtual bool handles_click {
            get { return false; }
        }

        // Reads the state again after one of the user's commands has changed something.
        protected virtual void refresh () {}

        protected virtual string action (string key) {
            return events != null ? events.text (key) : "";
        }

        protected virtual bool has_action (string key) {
            return events != null && events.has (key);
        }

        // The "size" setting: columns and rows.
        protected static void read_size (Settings? settings, ref int columns, ref int rows) {
            if (settings == null || !settings.has ("size")) {
                return;
            }
            var size = settings.numbers ("size");
            if (size.length != 2 || size[0] < 1 || size[1] < 1) {
                warning ("config: \"size\" takes columns and rows, such as [2, 1]");
                return;
            }
            columns = (int) double.min (size[0], FULL_WIDTH);
            rows = (int) double.min (size[1], FULL_WIDTH);
        }

        protected void run_action (string line) {
            if (line != "") {
                Command.act.begin (line, null, null, (source, result) => refresh ());
            }
        }

        private Gtk.GestureClick add_click (uint button) {
            var click = new Gtk.GestureClick ();
            click.button = button;
            // Claiming the click keeps the pill from reacting to it too.
            click.pressed.connect ((gesture, presses, x, y) => {
                if (!Buttons.covers (gesture.widget, x, y)) {
                    gesture.set_state (Gtk.EventSequenceState.CLAIMED);
                }
            });
            add_controller (click);
            return click;
        }

        protected virtual void primary_click () {
            run_action (action ("on-click"));
        }

        private void on_left_click () {
            primary_click ();
        }

        private void on_right_click () {
            run_action (action ("on-right-click"));
        }

        private void on_open () {
            open_requested (opens);
        }

        private bool on_scroll (double dx, double dy) {
            run_action (action (dy < 0 ? "on-scroll-up" : "on-scroll-down"));
            return true;
        }

        private static Module? create_builtin (string name, Settings? settings, Niri niri,
            string output) {
            Module module;
            int columns = 2;
            int rows = 1;
            switch (name) {
                case "clock":
                    module = new ClockModule (format_of (settings, "%H:%M"));
                    module.opens = { "calendar" };
                    break;
                case "date":
                    module = new ClockModule (format_of (settings, "%A %e %B"));
                    break;
                case "workspaces":
                    module = new WorkspacesModule (niri, output);
                    columns = FULL_WIDTH;
                    module.slim = true;
                    break;
                case "title":
                    // The limit matters in the idle pill, which is otherwise as wide as the title.
                    int limit = settings != null
                        ? (int) settings.number ("max-chars", 40, 8, 400) : 40;
                    module = new TitleModule (niri, output, limit);
                    columns = FULL_WIDTH;
                    module.slim = true;
                    break;
                case "calendar":
                    module = new CalendarModule ();
                    columns = FULL_WIDTH;
                    module.slim = true;
                    break;
                default:
                    return null;
            }
            read_size (settings, ref columns, ref rows);
            module.columns = columns;
            module.rows = rows;
            return module;
        }

        private static string format_of (Settings? settings, string fallback) {
            return settings != null ? settings.text ("format", fallback) : fallback;
        }
    }
}
