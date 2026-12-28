// Whether a reading is normal, a warning or critical.
namespace Island {
    public class Level : Object {
        public const string NORMAL = "normal";
        public const string WARNING = "warning";
        public const string CRITICAL = "critical";
        // Leaving a level takes this much more than reaching it, so that a value hovering at a
        // limit doesn't alert again and again.
        private const double MARGIN = 3;

        private double warning_at;
        private double critical_at;
        // True where small values are the bad ones, as with a battery.
        private bool falling;
        private string current = NORMAL;

        public Level (double warning_at, double critical_at, bool falling = false) {
            double sign = falling ? -1 : 1;
            this.warning_at = sign * warning_at;
            this.critical_at = sign * critical_at;
            this.falling = falling;
        }

        public string of (double value) {
            double severity = falling ? -value : value;
            double held = current == CRITICAL ? MARGIN : 0;
            if (severity >= critical_at - held) {
                current = CRITICAL;
            } else if (severity >= warning_at - (current != NORMAL ? MARGIN : 0)) {
                current = WARNING;
            } else {
                current = NORMAL;
            }
            return current;
        }
    }
}
