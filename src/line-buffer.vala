// Takes a command's output as it comes and hands out the newest whole line.
namespace Island {
    public class LineBuffer : Object {
        // A longer line is dropped, so that a runaway command can't fill the memory.
        private const int LONGEST = 1024 * 1024;

        private ByteArray pending = new ByteArray ();
        private bool overlong = false;

        // Only the newest line matters: each one replaces what the one before it showed.
        public string? feed (uint8[] data) {
            int end = data.length - 1;
            while (end >= 0 && data[end] != '\n') {
                end--;
            }
            if (end < 0) {
                keep (data);
                return null;
            }
            int start = end - 1;
            while (start >= 0 && data[start] != '\n') {
                start--;
            }
            string? line = null;
            if (start < 0) {
                keep (data[0:end]);
                line = take ();
            } else {
                pending = new ByteArray ();
                overlong = false;
                keep (data[start + 1:end]);
                line = take ();
            }
            keep (data[end + 1:data.length]);
            return line;
        }

        // What is left when the output ends without a line break.
        public string? finish () {
            return pending.len > 0 ? take () : null;
        }

        private void keep (uint8[] data) {
            if (overlong || pending.len + data.length > LONGEST) {
                overlong = true;
                pending = new ByteArray ();
                return;
            }
            pending.append (data);
        }

        private string? take () {
            string? line = null;
            if (!overlong) {
                pending.append ({ 0 });
                unowned string text = (string) pending.data;
                line = text.validate () ? text.dup () : text.make_valid ();
            }
            pending = new ByteArray ();
            overlong = false;
            return line;
        }
    }
}
