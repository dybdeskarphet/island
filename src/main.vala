// Application startup, stylesheet loading and actions that keybinds can call.
namespace Island {
    // GTK still supports this function, but Vala marks its parent class StyleContext as deprecated.
    [CCode (cname = "gtk_style_context_add_provider_for_display", cheader_filename = "gtk/gtk.h")]
    private extern void add_style_provider (Gdk.Display display, Gtk.StyleProvider provider,
        uint priority);

    public class Application : Gtk.Application {
        private IslandWindow window;

        public Application () {
            Object (application_id: "io.github.dybdeskarphet.island");
        }

        protected override void startup () {
            base.startup ();
            load_style ();

            var toggle = new SimpleAction ("toggle", null);
            toggle.activate.connect (() => window.toggle ());
            add_action (toggle);
        }

        protected override void activate () {
            if (window == null) {
                window = new IslandWindow (this);
            }
            window.present ();
        }

        private void load_style () {
            var provider = new Gtk.CssProvider ();
            provider.load_from_resource ("/island/style.css");
            add_style_provider (
                Gdk.Display.get_default (), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
        }
    }

    public static int main (string[] args) {
        // The CPU renderer uses the least memory here. Set GSK_RENDERER to override.
        Environment.set_variable ("GSK_RENDERER", "cairo", false);
        return new Application ().run (args);
    }
}
