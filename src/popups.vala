// Briefly shows a module in the pill when what it reports changes, such as the volume.
namespace Island {
    public class Popups : Object {
        // Sources report their first values as they connect, which is not news.
        private const int QUIET_AT_START_MS = 1000;

        private PopupWatch[] watches = {};
        private uint timer = 0;

        public Popups (Services services) {
            var config = services.config;
            foreach (unowned string name in config.popups) {
                var settings = config.modules.lookup (name);
                var source = settings != null ? services.source (name, settings) : null;
                if (source == null) {
                    warning ("config: \"popups\" takes modules with a \"source\" or \"exec\"");
                    continue;
                }
                watches += new PopupWatch (name, settings, source, services.alerts,
                    config.popup_ms);
            }
            timer = Timeout.add (QUIET_AT_START_MS, () => {
                timer = 0;
                foreach (unowned PopupWatch watch in watches) {
                    watch.armed = true;
                }
                return Source.REMOVE;
            });
        }

        public void stop () {
            if (timer != 0) {
                GLib.Source.remove (timer);
                timer = 0;
            }
            foreach (unowned PopupWatch watch in watches) {
                watch.stop ();
            }
            watches = {};
        }
    }

    private class PopupWatch : Object {
        public bool armed = false;

        private string name;
        private Settings settings;
        private Provider source;
        private Alerts alerts;
        private int duration_ms;
        private string last = "";
        private ulong handler;

        public PopupWatch (string name, Settings settings, Provider source, Alerts alerts,
            int duration_ms) {
            this.name = name;
            this.settings = settings;
            this.source = source;
            this.alerts = alerts;
            this.duration_ms = duration_ms;
            remember ();
            handler = source.updated.connect (on_updated);
            source.watch ();
        }

        public void stop () {
            source.disconnect (handler);
            source.unwatch ();
        }

        // What has to differ to be news: the source's "key", or else the text.
        private bool remember () {
            var output = source.output;
            if (output == null || !output.visible) {
                return false;
            }
            var key = output.field ("key") ?? output.text;
            bool changed = key != last;
            last = key;
            return changed;
        }

        private void on_updated () {
            if (!remember () || !armed) {
                return;
            }
            var output = source.output;
            var alert = new Alert ();
            alert.name = name;
            alert.classes = { "popup", name };
            alert.icon = output.resolve (settings, "icon");
            alert.image = output.field ("image") ?? "";
            alert.duration_ms = duration_ms;
            alert.show_when_hidden = true;
            if (settings.text ("type") == "slider") {
                double min = settings.number ("min", 0, -1000000, 1000000);
                double max = double.max (min + 1, settings.number ("max", 100, -1000000, 1000000));
                alert.value = ((output.value - min) / (max - min)).clamp (0, 1);
                alert.text = "%d%%".printf ((int) Math.round (alert.value * 100));
            } else {
                var title = output.field ("title") ?? output.resolve (settings, "title");
                var subtitle = output.field ("subtitle") ?? "";
                alert.text = title == "" ? output.text
                    : subtitle == "" ? title : "%s · %s".printf (title, subtitle);
            }
            alerts.announce (alert);
        }
    }
}
