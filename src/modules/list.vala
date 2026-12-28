// Rows made from what a source reports, such as networks or audio outputs. Rows that name a
// "section" are grouped, under the heading the list's "sections" gives it.
namespace Island {
    public class ListModule : CustomModule {
        private const int MAX_HEIGHT = 360;

        private Gtk.ScrolledWindow scroller = new Gtk.ScrolledWindow ();
        private Gtk.Box entries = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private HashTable<string, ListRow> built =
            new HashTable<string, ListRow> (str_hash, str_equal);
        // By section, made once so that a field being typed into stays where it is.
        private HashTable<string, Gtk.Box> groups =
            new HashTable<string, Gtk.Box> (str_hash, str_equal);
        private HashTable<string, Gtk.Label> headings =
            new HashTable<string, Gtk.Label> (str_hash, str_equal);
        private Buttons header_buttons = new Buttons ();
        private Gtk.Label remark = new Gtk.Label ("");
        private Gtk.Label empty = new Gtk.Label ("");
        private Gtk.Box content = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
        private Gtk.Box header = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        // Rows the user has unfolded, which a rebuild of the list keeps open.
        private GenericSet<string> unfolded = new GenericSet<string> (str_hash, str_equal);

        private bool on_fitted_page = false;
        // Nothing has arrived yet, so there is nothing to size a page by.
        private bool has_rows = false;

        // A list that is part of another module is given its source here.
        public ListModule (Settings settings, Provider? provider = null) {
            this.settings = settings;
            source = provider;
            content.add_css_class ("list-content");
            content.hexpand = true;

            // A heading and buttons that act on the whole list, such as clearing it.
            var heading = new Gtk.Label (settings.text ("title"));
            heading.add_css_class ("list-title");
            heading.ellipsize = Pango.EllipsizeMode.END;
            heading.xalign = 0;
            remark.add_css_class ("list-subtitle");
            remark.ellipsize = Pango.EllipsizeMode.END;
            remark.xalign = 1;
            remark.hexpand = true;
            header_buttons.set_entries (settings.objects ("buttons"));
            header_buttons.picked.connect (on_header_button);
            header.add_css_class ("list-header");
            header.append (heading);
            // A word on the whole list, such as how much of something is in use.
            header.append (remark);
            header.append (header_buttons);
            header.visible = heading.label != "" || header_buttons.visible
                || settings.text ("subtitle") != "";
            content.append (header);

            empty.add_css_class ("placeholder");
            empty.label = settings.text ("empty");
            empty.vexpand = true;
            empty.valign = Gtk.Align.CENTER;
            empty.visible = false;
            content.append (empty);

            // Long lists scroll instead of pushing the island off the screen. They still use all
            // the room a page has, and their scrollbar sits beside the rows, not over them.
            scroller.vexpand = true;
            scroller.overlay_scrolling = false;
            scroller.hscrollbar_policy = Gtk.PolicyType.NEVER;
            scroller.propagate_natural_height = true;
            scroller.max_content_height =
                (int) settings.number ("max-height", MAX_HEIGHT, 40, 4000);
            entries.add_css_class ("entries");
            entries.valign = Gtk.Align.START;
            scroller.child = entries;
            content.append (scroller);
            append (content);
        }

        public override bool hugs {
            get { return on_fitted_page && has_rows; }
        }

        public override bool ready {
            get { return has_rows; }
        }

        public override void fit_page (int room) {
            on_fitted_page = true;
            scroller.max_content_height = int.max (scroller.max_content_height, room);
        }

        public override Gtk.Widget? take_header () {
            if (header.parent != content) {
                return null;
            }
            content.remove (header);
            return header;
        }

        protected override bool handles_click {
            get { return true; }
        }

        protected override void show_view (View view, Output output) {
            header_buttons.show_output (output);
            remark.label = View.fill (settings.text ("subtitle"), output);

            // Rows that haven't changed are kept, so a long list costs little to update.
            var previous = (owned) built;
            built = new HashTable<string, ListRow> (str_hash, str_equal);
            Gtk.Widget[] top = {};
            var grouped = new HashTable<string, GenericArray<Gtk.Widget>> (str_hash, str_equal);
            foreach (unowned Settings item in output.items) {
                var key = item.to_text ();
                var row = previous.lookup (key);
                if (row == null || built.contains (key)) {
                    row = new_row (item);
                }
                built.insert (key, row);

                var section = item.text ("section");
                if (section == "") {
                    top += row;
                    continue;
                }
                if (grouped.lookup (section) == null) {
                    grouped.insert (section, new GenericArray<Gtk.Widget> ());
                    var heading = heading_of (section);
                    if (heading != null) {
                        top += heading;
                    }
                    top += group_of (section);
                }
                grouped.lookup (section).add (row);
            }
            // Take out before putting in, as a row may have changed section.
            foreach (unowned string section in groups.get_keys ()) {
                var rows = grouped.lookup (section);
                drop_others (groups.lookup (section), rows != null ? rows.data : null);
            }
            drop_others (entries, top);
            foreach (unowned string section in grouped.get_keys ()) {
                put_in_order (groups.lookup (section), grouped.lookup (section).data);
            }
            put_in_order (entries, top);

            empty.visible = output.items.length == 0 && empty.label != "";
            has_rows = true;
            if (settings.boolean ("keep-height", false)) {
                keep_height ();
            }
            // One that keeps its height holds its place while there are no rows at all.
            scroller.visible = output.items.length > 0
                || (scroller.min_content_height > 0 && empty.label == "");
            tell_shown ();
        }

        // For rows that come and go by themselves, which would have the island bobbing.
        private void keep_height () {
            int natural;
            entries.measure (Gtk.Orientation.VERTICAL, -1, null, out natural, null, null);
            scroller.min_content_height = int.max (scroller.min_content_height,
                int.min (natural, scroller.max_content_height));
        }

        private static void drop_others (Gtk.Box box, Gtk.Widget[]? wanted) {
            var child = box.get_first_child ();
            while (child != null) {
                var next = child.get_next_sibling ();
                bool keep = false;
                foreach (unowned Gtk.Widget widget in wanted) {
                    keep = keep || widget == child;
                }
                if (!keep) {
                    box.remove (child);
                }
                child = next;
            }
        }

        // Moves only what is out of place, so the focused row never leaves the window.
        private static void put_in_order (Gtk.Box box, Gtk.Widget[] widgets) {
            Gtk.Widget? previous = null;
            foreach (unowned Gtk.Widget widget in widgets) {
                if (widget.parent == null) {
                    box.insert_child_after (widget, previous);
                } else if (widget.get_prev_sibling () != previous) {
                    box.reorder_child_after (widget, previous);
                }
                previous = widget;
            }
        }

        private Gtk.Box group_of (string section) {
            var group = groups.lookup (section);
            if (group == null) {
                group = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
                group.add_css_class ("group");
                group.add_css_class (section);
                // So the rounded corners cut the rows' hover colour.
                group.overflow = Gtk.Overflow.HIDDEN;
                groups.insert (section, group);
            }
            return group;
        }

        private Gtk.Label? heading_of (string section) {
            var titles = settings.child ("sections");
            var title = titles != null ? titles.text (section) : "";
            if (title == "") {
                return null;
            }
            var heading = headings.lookup (section);
            if (heading == null) {
                heading = new Gtk.Label (title);
                heading.add_css_class ("section-title");
                heading.xalign = 0;
                headings.insert (section, heading);
            }
            return heading;
        }

        private ListRow new_row (Settings item) {
            var row = new ListRow (item, settings,
                unfolded.contains (item.text ("id", item.text ("title"))));
            row.picked.connect (on_picked);
            row.dismissed.connect (on_dismissed);
            row.button_picked.connect (on_button);
            row.entered.connect (on_entered);
            row.cancelled.connect (on_cancelled);
            row.folded.connect (on_folded);
            return row;
        }

        // The id is passed in the environment, never pasted into the command, because names such
        // as a network's come from strangers and could otherwise run as shell code.
        private void on_picked (ListRow row) {
            var line = settings.text ("on-click");
            if (line != "") {
                Command.act.begin (line, row.id, null, (object, result) => refresh ());
            } else if (source != null) {
                source.run ("pick", row.id);
            }
            if (row.closes) {
                close_requested ();
            }
        }

        private void on_dismissed (ListRow row) {
            if (source != null) {
                source.run ("dismiss", row.id);
            }
        }

        private void on_button (ListRow row, Settings button) {
            if (button.has ("on-click")) {
                Command.act.begin (button.text ("on-click"), row.id, null,
                    (object, result) => refresh ());
            } else if (source != null) {
                source.run (button.text ("action"), row.id);
            }
        }

        private void on_entered (ListRow row, string text) {
            var line = settings.text ("on-input");
            if (line != "") {
                Command.act.begin (line, row.id, text, (object, result) => refresh ());
            } else if (source != null) {
                source.enter (row.id, text);
            }
        }

        private void on_cancelled (ListRow row) {
            if (source != null) {
                source.run ("cancel", row.id);
            }
        }

        private void on_folded (ListRow row, bool away) {
            if (away) {
                unfolded.remove (row.id);
            } else {
                unfolded.add (row.id);
            }
            content_changed ();
        }

        protected override void shown_changed () {
            base.shown_changed ();
            tell_shown ();
            // Only on leaving: the same source may have a list on another screen.
            if (!shown && source != null) {
                source.run ("hidden");
            }
        }

        // Lets a source know its rows are on screen, so it can count them as read.
        private void tell_shown () {
            if (shown && source != null) {
                source.run ("shown");
            }
        }

        private void on_header_button (Settings button) {
            if (button.has ("on-click")) {
                run_action (button.text ("on-click"));
            } else if (source != null) {
                source.run (button.text ("action"));
            }
        }
    }
}
