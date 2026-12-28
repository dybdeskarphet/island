// Where a module gets its data, and what it can be told to do.
namespace Island {
    public abstract class Provider : Object {
        public signal void updated ();

        public Output? output { get; protected set; }

        private string published = "";

        // For sources that only do work while something shows them.
        public virtual void watch () {}

        public virtual void unwatch () {}

        public virtual void stop () {}

        public virtual void refresh () {}

        // A slider was moved.
        public virtual void set_value (double value) {}

        // A tile, button or list row was clicked.
        public virtual void run (string action, string id = "") {}

        // Text was typed into a list row.
        public virtual void enter (string id, string text) {}

        // Tells the modules about a new state, given the same way a command would print it.
        protected void publish (Json.Object state) {
            var node = new Json.Node (Json.NodeType.OBJECT);
            node.set_object (state);
            var line = Json.to_string (node, false);
            if (line != published) {
                published = line;
                output = Output.parse (line);
                updated ();
            }
        }

        // There is nothing to show, such as on a machine without the hardware.
        protected void publish_missing () {
            var object = new Json.Object ();
            object.set_boolean_member ("visible", false);
            publish (object);
        }

        protected static string contents_of (string path) {
            string content;
            try {
                FileUtils.get_contents (path, out content);
            } catch (FileError error) {
                return "";
            }
            return content;
        }

        // Zero if there is no such file, as for most things under /sys.
        protected static double number_in (string folder, string file) {
            return double.parse (contents_of (Path.build_filename (folder, file)).strip ());
        }

        // Adds a row to the page of a source that lists what it knows about one thing.
        protected static Json.Object detail (Json.Array items, string kind) {
            var item = new Json.Object ();
            item.set_string_member ("id", kind);
            item.set_string_member ("kind", kind);
            item.set_string_member ("section", "details");
            items.add_object_element (item);
            return item;
        }
    }
}
