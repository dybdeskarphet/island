// Lets clicks on the transparent part of the surface reach the windows below.
namespace Island {
    public class InputRegion {
        public static void apply (Gdk.Surface surface, int surface_width, Pill pill,
            Config config) {
            Cairo.RectangleInt bounds = {};
            if (pill.state == State.HIDDEN) {
                bounds.width = config.hotspot_width > 0 ? config.hotspot_width : pill.idle_width;
                bounds.height = config.hotspot_height;
            } else {
                int gap = pill.widget.margin_top;
                bounds.width = pill.current_width;
                // With auto-hide the gap above the pill counts too, or the pointer would "leave".
                // The same goes for an open island, which closes when the pointer leaves.
                bool from_edge = config.auto_hide || pill.state == State.EXPANDED;
                bounds.y = from_edge ? 0 : gap;
                bounds.height = gap - bounds.y + pill.current_height;
            }
            bounds.x = (surface_width - bounds.width) / 2;
            surface.set_input_region (new Cairo.Region.rectangle (bounds));
        }
    }
}
