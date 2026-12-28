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

        // What was last said no longer holds, and there is nothing new to say yet.
        protected void withdraw () {
            output = null;
            published = "";
        }

        // Something private that programs are using, such as the microphone.
        protected void publish_use (int count, string[] apps) {
            var object = new Json.Object ();
            object.set_string_member ("text", count.to_string ());
            object.set_int_member ("value", count);
            object.set_string_member ("state", count > 0 ? "on" : "off");
            object.set_string_member ("app", string.joinv (", ", apps));
            object.set_boolean_member ("active", count > 0);
            object.set_boolean_member ("alert", count > 0);
            publish (object);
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
