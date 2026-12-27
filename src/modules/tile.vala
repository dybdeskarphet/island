// The block most modules are made of: a card that can follow a state.
namespace Island {
    public class TileModule : CustomModule {
        private Card card;

        public TileModule (Settings settings) {
            this.settings = settings;
            card = new Card (settings.strings ("parts", View.PARTS));
            card.set_wrap ((int) settings.number ("wrap", 1, 1, 10));
            card.buttons.set_entries (settings.objects ("buttons"));
            card.buttons.picked.connect (on_button);
            if (settings.has ("buttons")) {
                card.set_fill ();
            }
            append (card);
        }

        // Called once the size is known. "layout" puts the icon above the text ("column") or
        // beside it ("row"). Without it, narrow and tall tiles stack and wide ones don't.
        public void arrange () {
            var layout = settings.text ("layout");
            if (layout != "" && layout != "row" && layout != "column") {
                warning ("config: \"layout\" is \"row\" or \"column\", not \"%s\"", layout);
                layout = "";
            }
            bool stacked = layout == "" ? columns == 1 || rows > 1 : layout == "column";
            card.set_stacked (stacked);
            // There is no room for a second line under an icon in one cell.
            card.single_line = columns == 1 && rows == 1;
            card.update (View.of (settings, null, null));
        }

        // In the idle pill there is only room for one line.
        public void arrange_in_bar () {
            card.set_stacked (false);
            card.single_line = true;
            card.update (View.of (settings, null, null));
        }

        protected override void show_view (View view, Output output) {
            card.update (view);
            card.buttons.show_output (output);
        }

        private void on_button (Settings button) {
            var state = source != null && source.output != null
                ? source.output.state_of (button) : null;
            var chosen = state != null && state.has ("on-click") ? state : button;
            if (chosen.has ("on-click")) {
                run_action (chosen.text ("on-click"));
            } else if (source != null) {
                source.run (button.text ("action"));
            }
        }
    }
}
