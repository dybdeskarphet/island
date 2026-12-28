// When an alert is up by a limit of the user's own, whatever the source thinks of it.
namespace Island {
    public class AlertRule : Object {
        // Unless "margin" says otherwise, how far back a value must go to end the alert, as a
        // share of the limit. Without it a value hovering there would alert again and again.
        private const double MARGIN = 0.03;

        private bool has_above = false;
        private bool has_below = false;
        private double above = 0;
        private double below = 0;
        private double margin = -1;
        private string[] states = {};
        private string level = Level.CRITICAL;
        private bool matched = false;

        // Null if the settings set no limit that can be read, which leaves the alert to the
        // source. A limit that can't be read must not stand for one that everything passes.
        public static AlertRule? read (Settings options) {
            var rule = new AlertRule ();
            rule.above = options.number ("above", double.NAN, -double.MAX, double.MAX);
            rule.below = options.number ("below", double.NAN, -double.MAX, double.MAX);
            rule.has_above = !rule.above.is_nan ();
            rule.has_below = !rule.below.is_nan ();
            if (options.has ("is")) {
                var one = options.printable ("is");
                rule.states = one != "" ? new string[] { one } : options.strings ("is", {});
            }
            if (!rule.has_above && !rule.has_below && rule.states.length == 0) {
                return null;
            }
            rule.margin = options.number ("margin", -1, 0, double.MAX);
            var level = options.text ("level", Level.CRITICAL);
            if (level == Level.CRITICAL || level == Level.WARNING) {
                rule.level = level;
            } else {
                warning ("config: \"level\" must be \"warning\" or \"critical\"");
            }
            return rule;
        }

        // The report as it stands under this rule. All the limits given have to hold.
        public Output judge (Output output) {
            matched = matches (output);
            string[] classes = {};
            foreach (unowned string css_class in output.classes) {
                if (!is_level (css_class)) {
                    classes += css_class;
                }
            }
            if (matched) {
                classes += level;
            }
            // A state that names a level is the source's verdict. Any other stays, since the
            // module's "states" may pick its icon by it.
            var state = output.field ("state");
            var replaced = state != null && (state == Level.NORMAL || is_level (state))
                ? (matched ? level : Level.NORMAL) : null;
            return output.restated (matched, classes, replaced);
        }

        private static bool is_level (string name) {
            return name == Level.WARNING || name == Level.CRITICAL;
        }

        private bool matches (Output output) {
            if (states.length > 0 && !(output.state_name () in states)) {
                return false;
            }
            if ((has_above || has_below) && !output.has_value) {
                return false;
            }
            if (has_above && output.value < above - held (above)) {
                return false;
            }
            return !has_below || output.value <= below + held (below);
        }

        private double held (double limit) {
            if (!matched) {
                return 0;
            }
            return margin >= 0 ? margin : Math.fabs (limit) * MARGIN;
        }
    }
}
