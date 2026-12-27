// Base class of everything that can be placed in the island, and the factory for them.
namespace Island {
    public abstract class Module : Gtk.Box {
        // Emitted when the module may now need more or less room.
        public signal void content_changed ();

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

        // Called when the module enters a window, and again when it leaves. Undo in detach
        // whatever attach started, because timers and services outlive the widget.
        protected virtual void attach () {}

        protected virtual void detach () {}

        public static Module? create (string name, Config config, Niri niri, string output) {
            switch (name) {
                case "clock":
                    return new ClockModule (config.clock_format, "clock");
                case "date":
                    return new ClockModule (config.date_format, "date");
                case "workspaces":
                    return new WorkspacesModule (niri, output);
                case "title":
                    return new TitleModule (niri, output);
                default:
                    warning ("config: unknown module \"%s\"", name);
                    return null;
            }
        }
    }
}
