// The programs using the most processor time or memory, as rows of a list.
namespace Island {
    public class Program : Object {
        public string command = "";
        // One of its processes, to look up the full name and to act on.
        public int pid = 0;
        public int count = 0;
        public uint64 ticks = 0;
        public uint64 bytes = 0;
    }

    public class ProcessesProvider : PollProvider {
        // Processor use is a difference, so the first figures need two readings.
        private const int FIRST_MS = 500;
        private const double BYTES_PER_GIB = 1024.0 * 1024 * 1024;

        private bool by_memory;
        private int rows;
        // Each process's time at the last reading.
        private HashTable<int, uint64?> before =
            new HashTable<int, uint64?> (direct_hash, direct_equal);
        private uint64 total = 0;
        private uint64 idle = 0;
        private uint first = 0;

        // "sort" is "cpu" or "memory", "rows" how many programs to list.
        public ProcessesProvider (int interval, string sort, int rows) {
            base (interval);
            by_memory = sort == "memory";
            this.rows = rows;
        }

        public override void stop () {
            base.stop ();
            if (first != 0) {
                Source.remove (first);
                first = 0;
            }
            total = 0;
            before.remove_all ();
        }

        // A /proc/<pid>/stat line. The name is in brackets and may itself hold any character.
        public static bool parse (string line, out string command, out uint64 ticks) {
            command = "";
            ticks = 0;
            int open = line.index_of_char ('(');
            int close = line.last_index_of_char (')');
            if (open < 0 || close < open) {
                return false;
            }
            command = line[open + 1 : close];
            var fields = line.substring (close + 1).strip ().split (" ");
            if (fields.length < 13) {
                return false;
            }
            ticks = uint64.parse (fields[11]) + uint64.parse (fields[12]);
            return true;
        }

        // The pages only this process holds, from /proc/<pid>/statm. Counting shared ones would
        // count a browser's common memory once for each of its processes.
        public static uint64 own_pages (string statm) {
            var fields = statm.split (" ");
            if (fields.length < 3) {
                return 0;
            }
            uint64 resident = uint64.parse (fields[1]);
            uint64 shared = uint64.parse (fields[2]);
            return resident > shared ? resident - shared : 0;
        }

        // A readable name from a command line's first word, such as a long store path.
        public static string tidy (string path) {
            var name = Path.get_basename (path.split (" ", 2)[0]);
            if (name.has_suffix ("-wrapped")) {
                name = name.substring (0, name.length - "-wrapped".length);
            }
            return name.has_prefix (".") ? name.substring (1) : name;
        }

        protected override void read () {
            uint64 now, now_idle;
            if (!CpuProvider.parse (contents_of ("/proc/stat"), out now, out now_idle)) {
                publish_missing ();
                return;
            }
            var programs = scan ();
            if (total == 0) {
                first = Timeout.add (FIRST_MS, on_first);
                // Memory needs no second reading, processor time does.
                if (by_memory) {
                    show (programs, 0, 0);
                }
            } else if (now > total) {
                uint64 elapsed = now - total;
                show (programs, elapsed, 1.0 - (double) (now_idle - idle) / elapsed);
            }
            total = now;
            idle = now_idle;
        }

        private bool on_first () {
            first = 0;
            read ();
            return Source.REMOVE;
        }

        // Processes by name, with the processor time each used since the last reading.
        private List<Program> scan () {
            var found = new HashTable<string, Program> (str_hash, str_equal);
            var now = new HashTable<int, uint64?> (direct_hash, direct_equal);
            uint64 page = (uint64) Posix.sysconf (Posix._SC_PAGESIZE);
            try {
                var directory = Dir.open ("/proc");
                unowned string? entry;
                while ((entry = directory.read_name ()) != null) {
                    int pid = int.parse (entry);
                    if (pid <= 0) {
                        continue;
                    }
                    string command;
                    uint64 ticks;
                    if (!parse (contents_of ("/proc/%d/stat".printf (pid)),
                        out command, out ticks)) {
                        continue;
                    }
                    now.insert (pid, ticks);
                    var program = found.lookup (command);
                    if (program == null) {
                        program = new Program ();
                        program.command = command;
                        program.pid = pid;
                        found.insert (command, program);
                    }
                    program.count++;
                    // A file for every process, so only when the answer is shown.
                    if (by_memory) {
                        program.bytes +=
                            own_pages (contents_of ("/proc/%d/statm".printf (pid))) * page;
                    }
                    var earlier = before.lookup (pid);
                    if (earlier != null && ticks > earlier) {
                        program.ticks += ticks - earlier;
                    }
                }
            } catch (FileError error) {
                debug ("%s", error.message);
            }
            before = now;
            var result = new List<Program> ();
            foreach (unowned Program program in found.get_values ()) {
                result.append (program);
            }
            if (by_memory) {
                result.sort (compare_memory);
            } else {
                result.sort (compare_time);
            }
            return result;
        }

        private static int compare_time (Program a, Program b) {
            return a.ticks == b.ticks ? compare_memory (a, b) : a.ticks < b.ticks ? 1 : -1;
        }

        private static int compare_memory (Program a, Program b) {
            return a.bytes == b.bytes ? strcmp (a.command, b.command) : a.bytes < b.bytes ? 1 : -1;
        }

        private void show (List<Program> programs, uint64 elapsed, double busy) {
            uint64 memory, available;
            MemoryProvider.parse (contents_of ("/proc/meminfo"), out memory, out available);
            memory *= 1024;
            var items = new Json.Array ();
            int left = rows;
            foreach (unowned Program program in programs) {
                double share = by_memory
                    ? (memory > 0 ? (double) program.bytes / memory : 0)
                    : (elapsed > 0 ? (double) program.ticks / elapsed : 0);
                // Sorted, so from the first one that would read 0% there is nothing to tell.
                if (left-- == 0 || (!by_memory && share < 0.005)) {
                    break;
                }
                var line = contents_of ("/proc/%d/cmdline".printf (program.pid));
                var item = new Json.Object ();
                item.set_string_member ("id", program.pid.to_string ());
                item.set_string_member ("title",
                    line != "" ? tidy (line) : program.command);
                item.set_string_member ("note", by_memory
                    ? format_size (program.bytes, FormatSizeFlags.IEC_UNITS)
                    : "%.0f%%".printf (share * 100));
                item.set_double_member ("value", Math.round (share * 100));
                item.set_int_member ("count", program.count);
                item.set_string_member ("state", program.count > 1 ? "many" : "one");
                item.set_string_member ("section", "processes");
                items.add_object_element (item);
            }

            var state = new Json.Object ();
            state.set_int_member ("busy", (int) Math.round (busy.clamp (0, 1) * 100));
            var load = contents_of ("/proc/loadavg").split (" ");
            state.set_string_member ("load",
                load.length > 2 ? "%.2f".printf (double.parse (load[0])) : "");
            state.set_string_member ("used",
                "%.1f GiB".printf ((memory - available * 1024) / BYTES_PER_GIB));
            state.set_string_member ("total", "%.1f GiB".printf (memory / BYTES_PER_GIB));
            state.set_array_member ("items", items);
            publish (state);
        }
    }
}
