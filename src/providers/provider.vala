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
    }
}
