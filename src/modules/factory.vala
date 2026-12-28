// Makes the module a name in the config stands for: built in, or the user's own.
namespace Island {
    public class ModuleFactory : Object {
        public static Module? create (string name, Services services, string output) {
            var settings = services.config.modules.lookup (name);
            var module = create_builtin (name, settings, services, output);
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

        private static Module? create_builtin (string name, Settings? settings, Services services,
            string output) {
            var niri = services.niri;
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
                    columns = Module.FULL_WIDTH;
                    module.slim = true;
                    break;
                case "title":
                    // The limit matters in the idle pill, which is otherwise as wide as the title.
                    int limit = settings != null
                        ? (int) settings.number ("max-chars", 40, 8, 400) : 40;
                    module = new TitleModule (niri, output, limit);
                    columns = Module.FULL_WIDTH;
                    module.slim = true;
                    break;
                case "calendar":
                    module = new CalendarModule (settings,
                        settings != null ? services.source (name, settings) : null);
                    columns = Module.FULL_WIDTH;
                    module.slim = true;
                    break;
                default:
                    return null;
            }
            Module.read_size (settings, ref columns, ref rows);
            module.columns = columns;
            module.rows = rows;
            return module;
        }

        private static string format_of (Settings? settings, string fallback) {
            return settings != null ? settings.text ("format", fallback) : fallback;
        }
    }
}
