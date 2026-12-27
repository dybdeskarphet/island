// One dot for each workspace on this monitor.
namespace Island {
    public class WorkspacesModule : Module {
        private Niri niri;
        private string output;
        private ulong handler = 0;
        private string shown = "";

        public WorkspacesModule (Niri niri, string output) {
            this.niri = niri;
            this.output = output;
            spacing = 5;
            halign = Gtk.Align.CENTER;
            add_css_class ("workspaces");
        }

        protected override void attach () {
            handler = niri.changed.connect (update);
            update ();
        }

        protected override void detach () {
            niri.disconnect (handler);
        }

        private void update () {
            var workspaces = niri.workspaces_on (output);
            var state = new StringBuilder ();
            foreach (unowned Workspace workspace in workspaces) {
                state.append (string.joinv (" ", classes_of (workspace))).append (",");
            }
            if (state.str == shown) {
                return;
            }
            shown = state.str;

            while (get_first_child () != null) {
                remove (get_first_child ());
            }
            foreach (unowned Workspace workspace in workspaces) {
                var dot = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                dot.valign = Gtk.Align.CENTER;
                dot.css_classes = classes_of (workspace);
                append (dot);
            }
            content_changed ();
        }

        private static string[] classes_of (Workspace workspace) {
            string[] classes = { "dot" };
            if (workspace.is_active) {
                classes += "active";
            }
            if (workspace.is_focused) {
                classes += "focused";
            }
            if (workspace.is_urgent) {
                classes += "urgent";
            }
            return classes;
        }
    }
}
