// The tray's icons as a source's rows.
namespace Island {
    public class TrayProvider : Provider {
        private Tray tray;
        private bool passive;
        private ulong handler = 0;

        // "passive" also lists the icons that ask to be left out.
        public TrayProvider (Tray tray, bool passive) {
            this.tray = tray;
            this.passive = passive;
            handler = tray.changed.connect (read);
            tray.start ();
            read ();
        }

        // The tray outlives this, so the connection has to be removed by hand.
        public override void stop () {
            if (handler != 0) {
                tray.disconnect (handler);
                handler = 0;
            }
        }

        public override void run (string action, string id = "") {
            var item = tray.find (id);
            if (item == null) {
                return;
            }
            switch (action) {
                case "pick":
                    item.activate.begin ();
                    break;
                case "menu":
                    tray.open_menu (id);
                    break;
                case "context":
                    item.context ();
                    break;
                case "middle":
                    item.secondary ();
                    break;
                case "scroll-up":
                    item.scroll (-1);
                    break;
                case "scroll-down":
                    item.scroll (1);
                    break;
            }
        }

        private void read () {
            var rows = new Json.Array ();
            foreach (unowned TrayItem item in tray.items) {
                if (!item.ready || (item.status == "Passive" && !passive)) {
                    continue;
                }
                var row = new Json.Object ();
                row.set_string_member ("id", item.key);
                row.set_string_member ("title", item.title);
                row.set_string_member ("image", item.picture);
                row.set_string_member ("state", item.status);
                row.set_boolean_member ("menu", item.menu_path != "");
                row.set_boolean_member ("menu-only", item.menu_only);
                rows.add_object_element (row);
            }
            var state = new Json.Object ();
            state.set_string_member ("text", rows.get_length ().to_string ());
            // An empty tray takes no room.
            state.set_boolean_member ("visible", rows.get_length () > 0);
            state.set_array_member ("items", rows);
            publish (state);
        }
    }
}
