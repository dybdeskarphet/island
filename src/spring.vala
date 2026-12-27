// A damped spring that moves a value towards a target, used for all animation.
namespace Island {
    public class Spring {
        // Longer frames are cut into steps this small, so a stall can't make it explode.
        private const double MAX_STEP = 1.0 / 240.0;
        private const double MAX_FRAME = 0.1;
        private const double REST_DISTANCE = 0.5;
        private const double REST_VELOCITY = 2.0;

        public double value { get; private set; }
        public double target { get; set; }

        private double velocity = 0;
        private double stiffness;
        private double damping;

        public Spring (double stiffness, double damping) {
            this.stiffness = stiffness;
            this.damping = damping;
        }

        // Jumps to a value without animating.
        public void snap (double position) {
            value = position;
            target = position;
            velocity = 0;
        }

        public bool at_rest {
            get { return value == target && velocity == 0; }
        }

        public void advance (double seconds) {
            double remaining = double.min (seconds, MAX_FRAME);

            while (remaining > 0) {
                double step = double.min (remaining, MAX_STEP);
                velocity += (stiffness * (target - value) - damping * velocity) * step;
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
