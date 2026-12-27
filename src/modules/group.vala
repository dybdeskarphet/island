// A row or column of other building blocks.
namespace Island {
    public class GroupModule : Module {
        private Module[] children = {};

        public GroupModule (string key, Settings settings, Services services) {
            bool column = settings.text ("type") == "column";
            orientation = column ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL;
            add_css_class (settings.text ("type"));
            homogeneous = !column;

            int index = 0;
            foreach (var node in settings.elements ("children")) {
                if (node.get_node_type () != Json.NodeType.OBJECT) {
                    warning ("config: the children of \"%s\" must be objects", key);
                    continue;
                }
                var entry = new Settings (node.get_object ());
                var child = CustomModule.create_custom (
                    "%s/%d".printf (key, index++), entry, services);
                if (child != null) {
                    child.apply_common (entry);
                    child.content_changed.connect (forward);
                    children += child;
                    append (child);
                }
            }
        }

        protected override void shown_changed () {
            foreach (unowned Module child in children) {
                child.shown = shown;
            }
        }

        private void forward () {
            content_changed ();
        }
    }
}
