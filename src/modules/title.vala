// Title of the window that is active on this monitor.
namespace Island {
    public class TitleModule : Module {
        private const int MAX_CHARACTERS = 40;

        private Gtk.Label label = new Gtk.Label ("");
        private Niri niri;
        private string output;
        private ulong handler = 0;

        public TitleModule (Niri niri, string output) {
            this.niri = niri;
            this.output = output;
            halign = Gtk.Align.CENTER;
            visible = false;
            label.ellipsize = Pango.EllipsizeMode.END;
            label.max_width_chars = MAX_CHARACTERS;
            add_css_class ("title");
            append (label);
        }

        protected override void attach () {
            handler = niri.changed.connect (update);
            update ();
        }

        protected override void detach () {
            niri.disconnect (handler);
        }

        private void update () {
            var title = niri.title_on (output);
            if (label.label == title) {
                return;
            }
            label.label = title;
            visible = title != "";
            content_changed ();
        }
    }
}
