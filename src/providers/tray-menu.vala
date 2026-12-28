// The menu of the tray icon last asked about, as a list's rows.
namespace Island {
    public class TrayMenuProvider : Provider {
        private const string BACK = "back";

        private TrayMenu menu;
        private ulong handler = 0;
        private int watchers = 0;
        private uint leaving = 0;

        public TrayMenuProvider (Tray tray) {
            menu = tray.menu;
            handler = menu.changed.connect (read);
            tray.start ();
            read ();
        }

        // The menu outlives this, so the connection has to be removed by hand.
        public override void stop () {
            if (handler != 0) {
                menu.disconnect (handler);
                handler = 0;
            }
            if (leaving != 0) {
                Source.remove (leaving);
                leaving = 0;
            }
        }

        public override void watch () {
            watchers++;
        }

        // Once no list shows it, the menu is left. Not at once: a page being swapped for another
        // hides the old list before showing the new one.
        public override void unwatch () {
            if (--watchers == 0 && leaving == 0) {
                leaving = Idle.add (() => {
                    leaving = 0;
                    if (watchers == 0) {
                        menu.close ();
                    }
                    return Source.REMOVE;
                });
            }
        }

        public override void run (string action, string id = "") {
            if (action != "pick") {
                return;
            }
            if (id == BACK) {
                menu.back ();
                return;
            }
            foreach (unowned TrayEntry entry in menu.entries) {
                if (entry.id.to_string () != id || !entry.enabled) {
                    continue;
                }
                if (entry.kind == "submenu") {
                    menu.enter (entry);
                } else {
                    menu.click (entry.id);
                }
                return;
            }
        }

        private void read () {
            // A page made now waits, rather than showing the last menu or none.
            if (!menu.loaded) {
                withdraw ();
                return;
            }
            var rows = new Json.Array ();
            if (menu.parent_name != "") {
                add (rows, BACK, menu.parent_name, BACK, 0);
            }
            // Separators become groups, as the island draws no lines.
            int group = 1;
            foreach (unowned TrayEntry entry in menu.entries) {
                if (entry.kind == "separator") {
                    group++;
                    continue;
                }
                var kind = entry.kind == "check" || entry.kind == "radio"
                    ? entry.kind + (entry.on ? "-on" : "-off") : entry.kind;
                var row = add (rows, entry.id.to_string (), entry.label, kind, group);
                if (!entry.enabled) {
                    row.set_string_member ("state", "disabled");
                } else if (entry.kind != "submenu") {
                    row.set_boolean_member ("closes", true);
                }
            }
            var state = new Json.Object ();
            state.set_string_member ("text", rows.get_length ().to_string ());
            state.set_string_member ("app", menu.app);
            state.set_array_member ("items", rows);
            publish (state);
        }

        private static Json.Object add (Json.Array rows, string id, string title, string kind,
            int group) {
            var row = new Json.Object ();
            row.set_string_member ("id", id);
            row.set_string_member ("title", title);
            row.set_string_member ("kind", kind);
            if (group > 0) {
                row.set_string_member ("section", "group-%d".printf (group));
            }
            rows.add_object_element (row);
            return row;
        }
    }
}
