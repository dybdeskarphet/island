// One dot for each workspace on this monitor.
namespace Island {
    public class WorkspacesModule : Module {
        private Gtk.Box dots = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Niri niri;
        private string output;
        private ulong handler = 0;
        private string drawn = "";

        public WorkspacesModule (Niri niri, string output) {
            this.niri = niri;
            this.output = output;
            add_css_class ("workspaces");
            dots.add_css_class ("dots");
            dots.halign = Gtk.Align.CENTER;
            dots.hexpand = true;
            append (dots);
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
            if (state.str == drawn) {
                return;
            }
            drawn = state.str;

            while (dots.get_first_child () != null) {
                dots.remove (dots.get_first_child ());
            }
            foreach (unowned Workspace workspace in workspaces) {
                var dot = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
                dot.valign = Gtk.Align.CENTER;
                dot.css_classes = classes_of (workspace);
                dots.append (dot);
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
