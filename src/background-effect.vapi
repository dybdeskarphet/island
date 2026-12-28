// Blur behind the island, asked for directly. GTK can do it itself for CSS "backdrop-filter", but
// then also blurs the empty space behind the island in software on every redraw, which made
// animating it cost four times as much.
// A .vapi file tells Vala about code written in C, here background-effect.c.
[CCode (cheader_filename = "background-effect.h", lower_case_cprefix = "island_blur_")]
namespace Island {
    [Compact]
    [CCode (cname = "IslandBlur", free_function = "island_blur_free")]
    public class Blur {
        [CCode (cname = "island_blur_new")]
        public static Blur? open (Gdk.Surface surface);

        // A rounded rectangle in the window. No size means no blur.
        [CCode (cname = "island_blur_set")]
        public void cover (int x, int y, int width, int height, int radius);
    }
}
