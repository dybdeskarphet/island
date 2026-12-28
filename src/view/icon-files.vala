// Finds an application's icon in the user's icon theme, without indexing the whole theme.
namespace Island {
    public class IconFiles : Object {
        // Those nearest to the 96 pixels a picture is shown from come first.
        private const string[] SIZES = { "64", "96", "128", "48", "256", "32" };
        private const string[] KINDS = { "apps", "status", "devices", "categories" };
        private const string[] TYPES = { ".svg", ".png" };

        // The system's icon theme.
        public static string theme = "hicolor";

        // Senders name icons, so the names remembered have to end somewhere.
        private const int REMEMBERED = 256;

        // What was found before, where "" stands for nothing.
        private static HashTable<string, string>? known = null;

        public static string? find (string name) {
            // A name with a slash would reach outside the theme's folders.
            if (name == "" || "/" in name) {
                return null;
            }
            if (known == null) {
                known = new HashTable<string, string> (str_hash, str_equal);
            }
            var path = known.lookup (name);
            if (path == null) {
                path = search (name, theme, data_folders ()) ?? "";
                if (known.size () >= REMEMBERED) {
                    known.remove_all ();
                }
                known.insert (name, path);
            }
            return path != "" ? path : null;
        }

        public static bool installed (string theme_name) {
            foreach (unowned string data in data_folders ()) {
                var index = Path.build_filename (data, "icons", theme_name, "index.theme");
                if (FileUtils.test (index, FileTest.EXISTS)) {
                    return true;
                }
            }
            return false;
        }

        // Looks again from now on, as after installing something.
        public static void forget () {
            known = null;
        }

        public static string? search (string name, string theme_name, string[] data_folders) {
            foreach (unowned string wanted in chain (theme_name, data_folders)) {
                foreach (unowned string data in data_folders) {
                    var root = Path.build_filename (data, "icons", wanted);
                    if (!FileUtils.test (root, FileTest.IS_DIR)) {
                        continue;
                    }
                    var found = search_theme (name, root);
                    if (found != null) {
                        return found;
                    }
                }
            }
            foreach (unowned string data in data_folders) {
                var path = Path.build_filename (data, "pixmaps", name + ".png");
                if (FileUtils.test (path, FileTest.EXISTS)) {
                    return path;
                }
            }
            return null;
        }

        private static string[] data_folders () {
            string[] folders = { Environment.get_user_data_dir () };
            foreach (unowned string folder in Environment.get_system_data_dirs ()) {
                folders += folder;
            }
            return folders;
        }

        // The theme, those it takes missing icons from, and "hicolor" which backs them all.
        private static string[] chain (string theme_name, string[] data_folders) {
            string[] themes = { theme_name };
            for (int i = 0; i < themes.length; i++) {
                foreach (unowned string parent in inherited (themes[i], data_folders)) {
                    if (parent != "hicolor" && !(parent in themes)) {
                        themes += parent;
                    }
                }
            }
            if (theme_name != "hicolor") {
                themes += "hicolor";
            }
            return themes;
        }

        private static string[] inherited (string theme_name, string[] data_folders) {
            foreach (unowned string data in data_folders) {
                var index = Path.build_filename (data, "icons", theme_name, "index.theme");
                if (!FileUtils.test (index, FileTest.EXISTS)) {
                    continue;
                }
                try {
                    var file = new KeyFile ();
                    file.set_list_separator (',');
                    file.load_from_file (index, KeyFileFlags.NONE);
                    return file.get_string_list ("Icon Theme", "Inherits");
                } catch (Error error) {
                    // A theme that inherits nothing has no such line.
                    debug ("%s: %s", index, error.message);
                    return {};
                }
            }
            return {};
        }

        // Themes name their folders "64x64/apps", "64/apps" or "apps/64".
        public static string? search_theme (string name, string root) {
            foreach (unowned string size in SIZES) {
                foreach (unowned string kind in KINDS) {
                    var found = search_folder (name, root, "%sx%s/%s".printf (size, size, kind))
                        ?? search_folder (name, root, "%s/%s".printf (kind, size))
                        ?? search_folder (name, root, "%s/%s".printf (size, kind));
                    if (found != null) {
                        return found;
                    }
                }
            }
            foreach (unowned string kind in KINDS) {
                var found = search_folder (name, root, "scalable/" + kind)
                    ?? search_folder (name, root, kind + "/scalable");
                if (found != null) {
                    return found;
                }
            }
            return null;
        }

        private static string? search_folder (string name, string root, string folder) {
            foreach (unowned string type in TYPES) {
                var path = Path.build_filename (root, folder, name + type);
                if (FileUtils.test (path, FileTest.EXISTS)) {
                    return path;
                }
            }
            return null;
        }
    }
}
