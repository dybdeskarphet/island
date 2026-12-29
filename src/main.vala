// Application startup, one island per monitor, reloading of settings and keybind actions.
namespace Island {
    // GTK still supports this function, but Vala marks its parent class StyleContext as deprecated.
    [CCode (cname = "gtk_style_context_add_provider_for_display", cheader_filename = "gtk/gtk.h")]
    private extern void add_style_provider (Gdk.Display display, Gtk.StyleProvider provider,
        uint priority);

    // Not a Gtk.Application: that one loads the whole icon theme as it starts, which is over 10 MB
    // for a large theme, and gives nothing the island uses.
    public class Application : GLib.Application {
        public const string ID = "io.github.dybdeskarphet.island";
        // Several file or monitor events arrive together, so wait for them to settle.
        private const int RELOAD_DELAY_MS = 200;

        private string config_directory;
        private Config config = new Config ();
        private Niri niri = new Niri ();
        private Services? services = null;
        private Inbox inbox;
        private Tray tray = new Tray ();
        private Gtk.CssProvider user_style = new Gtk.CssProvider ();
        private List<IslandWindow> windows = new List<IslandWindow> ();
        private FileMonitor? monitor = null;
        private uint reload_timer = 0;
        private bool running = false;

        public Application () {
            Object (application_id: ID, flags: ApplicationFlags.HANDLES_COMMAND_LINE);
            // GtkApplication would otherwise load the whole icon theme at startup, to add a
            // folder of icons the island doesn't have. That is over 10 MB for a large theme.
            set_resource_base_path (null);
        }

        // Commands arrive here in the running island, whoever typed them.
        public override int command_line (ApplicationCommandLine line) {
            var args = line.get_arguments ();
            if (args.length < 2) {
                if (line.get_is_remote ()) {
                    line.print_literal ("island is already running\n");
                }
                activate ();
                return 0;
            }
            var word = args.length > 2 ? args[2] : "";
            switch (args[1]) {
                case "toggle":
                    toggle_focused ();
                    break;
                case "show":
                    show_focused ();
                    break;
                case "open":
                    open_focused (word);
                    break;
                case "set":
                    return report (line,
                        services != null ? services.set_value (word, args[3]) : null);
                case "run":
                    return report (line,
                        services != null ? services.run (word, args[3]) : null);
                case "history":
                    line.print_literal (Cli.format_history (inbox.history (), word != ""));
                    break;
                case "dismiss":
                    if (word != "") {
                        inbox.clear ();
                    } else {
                        inbox.dismiss_latest ();
                    }
                    break;
                case "dnd":
                    if (word != "status") {
                        inbox.dont_disturb = word == "" ? !inbox.dont_disturb : word == "on";
                    }
                    line.print_literal (inbox.dont_disturb ? "on\n" : "off\n");
                    break;
                case "quit":
                    quit ();
                    break;
            }
            return 0;
        }

        // What a command says when it could not be done.
        private static int report (ApplicationCommandLine line, string? problem) {
            if (problem == null) {
                return 0;
            }
            line.printerr_literal (problem + "\n");
            return 1;
        }

        protected override void startup () {
            base.startup ();
            Gtk.init ();
            // Which theme to look application icons up in, before another one replaces it.
            IconFiles.theme = Gtk.Settings.get_default ().gtk_icon_theme_name;
            use_icon_theme ();
            config_directory = Environment.get_variable ("ISLAND_CONFIG_DIR")
                ?? Path.build_filename (Environment.get_user_config_dir (), "island");
            load_default_style ();
            inbox = new Inbox (niri);

            // Without this the commands' own process groups would outlive the island.
            Unix.signal_add (Posix.Signal.INT, quit_on_signal);
            Unix.signal_add (Posix.Signal.TERM, quit_on_signal);
            // Sent when the terminal it was started from closes.
            Unix.signal_add (Posix.Signal.HUP, quit_on_signal);

            inbox.arrived.connect (on_arrived);
            inbox.gone.connect (on_gone);
        }

        private void show_focused () {
            unowned IslandWindow? target = focused_window ();
            if (target != null) {
                target.peek ();
            }
        }

        private void open_focused (string page) {
            unowned IslandWindow? target = focused_window ();
            if (target != null) {
                target.open_page (page);
            }
        }

        private void on_arrived (Alert alert) {
            if (services != null) {
                alert.provider = services.notifications ();
                services.alerts.announce (alert);
            }
        }

        private void on_gone (string id) {
            if (services != null) {
                services.alerts.retract ("notification", id);
            }
        }

        protected override void shutdown () {
            if (services != null) {
                services.stop ();
            }
            base.shutdown ();
        }

        private bool quit_on_signal () {
            quit ();
            return Source.REMOVE;
        }

        protected override void activate () {
            if (running) {
                return;
            }
            running = true;
            // So that a config.json that can't be read still has the built-in modules.
            Presets.apply (config.modules, preset_json ());
            // Keeps running even when the settings leave no monitor to draw on.
            hold ();
            niri.listen.begin ();
            Gdk.Display.get_default ().get_monitors ().items_changed.connect (schedule_reload);
            watch_config ();
            reload ();
        }

        // The island of the monitor the user is working on, or any if that one has none.
        private unowned IslandWindow? focused_window () {
            var focused = niri.focused_output ();
            unowned IslandWindow? target = windows.length () > 0 ? windows.data : null;
            foreach (unowned IslandWindow window in windows) {
                if (window.output == focused) {
                    target = window;
                }
            }
            return target;
        }

        private void toggle_focused () {
            unowned IslandWindow? target = focused_window ();
            if (target != null) {
                target.toggle ();
            }
        }

        private void popup (Alert alert) {
            unowned IslandWindow? target = focused_window ();
            if (target != null) {
                target.popup (alert);
            }
        }

        // GTK indexes every icon of its theme, which costs about 8 MB for a large one. A small
        // theme covers the symbols, and IconFiles finds application icons one at a time.
        private void use_icon_theme () {
            var settings = Gtk.Settings.get_default ();
            if (config.icon_theme == "" || !IconFiles.installed (config.icon_theme)) {
                settings.reset_property ("gtk-icon-theme-name");
            } else {
                settings.gtk_icon_theme_name = config.icon_theme;
            }
        }

        private void load_default_style () {
            var display = Gdk.Display.get_default ();
            var provider = new Gtk.CssProvider ();
            provider.load_from_resource ("/island/style.css");
            add_style_provider (display, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
            // Above the user's GTK theme overrides, so style.css has the last word.
            add_style_provider (display, user_style, Gtk.STYLE_PROVIDER_PRIORITY_USER + 1);
        }

        private void watch_config () {
            var directory = File.new_for_path (config_directory);
            try {
                DirUtils.create_with_parents (config_directory, 0755);
                monitor = directory.monitor_directory (FileMonitorFlags.WATCH_MOVES);
                monitor.changed.connect (() => schedule_reload ());
            } catch (Error error) {
                warning ("%s: %s", config_directory, error.message);
            }
        }

        private void schedule_reload () {
            if (reload_timer != 0) {
                Source.remove (reload_timer);
            }
            reload_timer = Timeout.add (RELOAD_DELAY_MS, () => {
                reload_timer = 0;
                reload ();
                return Source.REMOVE;
            });
        }

        private static string preset_json () {
            try {
                var bytes = resources_lookup_data ("/island/presets.json", 0);
                return (string) bytes.get_data ();
            } catch (Error error) {
                critical ("presets: %s", error.message);
                return "{}";
            }
        }

        // Rebuilding every window is simpler than updating each setting in place.
        private void reload () {
            var loaded = Config.load (Path.build_filename (config_directory, "config.json"));
            if (loaded != null) {
                Presets.apply (loaded.modules, preset_json ());
                config = loaded;
            }

            use_icon_theme ();
            IconFiles.forget ();

            var style = Path.build_filename (config_directory, "style.css");
            if (FileUtils.test (style, FileTest.EXISTS)) {
                user_style.load_from_path (style);
            } else {
                user_style.load_from_string ("");
            }

            foreach (unowned IslandWindow window in windows) {
                window.teardown ();
            }
            windows = new List<IslandWindow> ();
            if (services != null) {
                services.alerts.raised.disconnect (popup);
                services.stop ();
            }
            var notification = config.modules.lookup ("notification");
            if (notification != null) {
                inbox.configure (notification);
                if (notification.boolean ("enabled", true)) {
                    inbox.start ();
                } else {
                    inbox.stop ();
                }
            }
            services = new Services (config, niri, inbox, tray);

            var monitors = Gdk.Display.get_default ().get_monitors ();
            for (uint i = 0; i < monitors.get_n_items (); i++) {
                var screen = (Gdk.Monitor) monitors.get_item (i);
                if (config.monitors.length > 0 && !((screen.connector ?? "") in config.monitors)) {
                    continue;
                }
                var window = new IslandWindow (services, screen);
                window.present ();
                windows.append (window);
            }
            services.alerts.raised.connect (popup);
            services.start_alerting ();
            services.start_popups ();
        }
    }

    private static bool is_running () {
        try {
            var bus = Bus.get_sync (BusType.SESSION);
            var reply = bus.call_sync ("org.freedesktop.DBus", "/org/freedesktop/DBus",
                "org.freedesktop.DBus", "NameHasOwner", new Variant ("(s)", Application.ID),
                new VariantType ("(b)"), DBusCallFlags.NONE, -1);
            return reply.get_child_value (0).get_boolean ();
        } catch (Error error) {
            warning ("session bus: %s", error.message);
            return false;
        }
    }

    [CCode (cname = "mallopt", cheader_filename = "malloc.h")]
    private extern int mallopt (int parameter, int value);
    [CCode (cname = "M_MMAP_THRESHOLD", cheader_filename = "malloc.h")]
    private extern const int M_MMAP_THRESHOLD;
    [CCode (cname = "M_TRIM_THRESHOLD", cheader_filename = "malloc.h")]
    private extern const int M_TRIM_THRESHOLD;
    private const int LARGE_ALLOCATION = 128 * 1024;

    // Settings GTK only reads from the environment. One the user already set is left alone.
    private static void tune () {
        // The CPU renderer uses the least memory here.
        string[] own = {};
        if (Environment.get_variable ("GSK_RENDERER") == null) {
            Environment.set_variable ("GSK_RENDERER", "cairo", true);
            own += "GSK_RENDERER";
        }
        // Leaves the blur protocol to the island (see background-effect.c). Both asking for it on
        // one window is a protocol error, so this is added to whatever the user set.
        var disabled = Environment.get_variable ("GDK_WAYLAND_DISABLE");
        const string BLUR = "ext_background_effect_manager_v1";
        if (disabled == null) {
            Environment.set_variable ("GDK_WAYLAND_DISABLE", BLUR, true);
            own += "GDK_WAYLAND_DISABLE";
        } else {
            Environment.set_variable ("GDK_WAYLAND_DISABLE", disabled + "," + BLUR, true);
        }
        Environment.set_variable (Command.OWN_SETTINGS, string.joinv (" ", own), true);
    }

    public static int main (string[] args) {
        if (args.length > 1) {
            if (args[1] == "help" || args[1] == "--help" || args[1] == "-h") {
                stdout.printf ("%s", Cli.USAGE);
                return 0;
            }
            if (args[1] == "version" || args[1] == "--version" || args[1] == "-v") {
                stdout.printf ("island %s\n", VERSION);
                return 0;
            }
            if (!Cli.is_valid (args[1 : args.length])) {
                stderr.printf ("%s", Cli.USAGE);
                return 2;
            }
            // Without this a command would start an island of its own.
            if (!is_running ()) {
                stderr.printf ("island is not running\n");
                return 1;
            }
        }
        tune ();
        // Left alone, glibc raises these limits after the first big picture is freed, and from
        // then on keeps such memory instead of returning it.
        mallopt (M_MMAP_THRESHOLD, LARGE_ALLOCATION);
        mallopt (M_TRIM_THRESHOLD, LARGE_ALLOCATION);
        return new Application ().run (args);
    }
}
