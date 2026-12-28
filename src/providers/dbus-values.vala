// Properties of a D-Bus object as its proxy last heard them.
namespace Island {
    public class DBusValues : Object {
        public static string text (DBusProxy proxy, string name) {
            var value = proxy.get_cached_property (name);
            return value != null ? value.get_string () : "";
        }

        public static bool flag (DBusProxy? proxy, string name) {
            var value = proxy != null ? proxy.get_cached_property (name) : null;
            return value != null && value.get_boolean ();
        }
    }
}
