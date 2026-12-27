// A damped spring that moves a value towards a target, used for all animation.
namespace Island {
    public class Spring {
        private const double STIFFNESS = 300.0;
        private const double DAMPING = 26.0;
        // Longer frames are cut into steps this small, so a stall can't make it explode.
        private const double MAX_STEP = 1.0 / 240.0;
        private const double MAX_FRAME = 0.1;
        private const double REST_DISTANCE = 0.5;
        private const double REST_VELOCITY = 2.0;

        public double value { get; private set; }
        public double target { get; set; }

        private double velocity = 0;

        public Spring (double initial) {
            value = initial;
            target = initial;
        }

        public bool at_rest {
            get { return value == target && velocity == 0; }
        }

        public void advance (double seconds) {
            double remaining = double.min (seconds, MAX_FRAME);

            while (remaining > 0) {
                double step = double.min (remaining, MAX_STEP);
                velocity += (STIFFNESS * (target - value) - DAMPING * velocity) * step;
                value += velocity * step;
                remaining -= step;
            }

            bool near = Math.fabs (target - value) < REST_DISTANCE;
            if (near && Math.fabs (velocity) < REST_VELOCITY) {
                value = target;
                velocity = 0;
            }
        }
    }
}
