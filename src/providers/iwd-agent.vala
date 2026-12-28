// What iwd calls when it needs a password. The system bus only lets root call this.
namespace Island {
    [DBus (name = "net.connman.iwd.Agent.Error")]
    public errordomain AgentError {
        CANCELED
    }

    [DBus (name = "net.connman.iwd.Agent")]
    public class IwdAgent : Object {
        // A password is wanted for this network, or no longer is.
        [DBus (visible = false)]
        public signal void asked (string network);
        [DBus (visible = false)]
        public signal void withdrawn ();

        private SourceFunc? resume = null;
        private string? answer = null;

        public async string request_passphrase (ObjectPath network) throws AgentError, Error {
            // Only one question at a time; an older one is given up.
            finish (null);
            resume = request_passphrase.callback;
            asked (network);
            yield;
            var given = (owned) answer;
            if (given == null) {
                throw new AgentError.CANCELED ("no password was given");
            }
            return given;
        }

        public void cancel (string reason) throws Error {
            finish (null);
            withdrawn ();
        }

        public void release () throws Error {}

        // The password typed, or null to give up.
        [DBus (visible = false)]
        public void finish (string? password) {
            if (resume == null) {
                return;
            }
            answer = password;
            var waiting = (owned) resume;
            resume = null;
            // Resumed from the main loop, so that the answer is in place when the call returns.
            Idle.add ((owned) waiting);
        }
    }
}
