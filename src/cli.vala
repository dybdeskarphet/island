// The commands of the island's command line, as in "island toggle".
namespace Island {
    public class Cli : Object {
        public const string USAGE = """Usage: island [command]

  (none)                   start the island
  toggle                   open or close it
  show                     bring a hidden island out without opening it
  open <module>            open it on a page, such as notification-list
  set <module> <value>     move a value: 50, +5 or -5, as in "set volume +5"
  run <module> <action>    what a click would do, as in "run volume toggle"
  history [--json|-j]      past notifications, newest first
  dismiss [--all|-a]       dismiss the latest notification, or all
  dnd [on|off|status]      do not disturb; without a word it switches
  quit                     stop the island
  version                  show which release this is
  help                     show this
""";

        // "args" starts with the command.
        public static bool is_valid (string[] args) {
            var word = args.length > 1 ? args[1] : "";
            switch (args[0]) {
                case "toggle":
                case "show":
                case "quit":
                    return args.length == 1;
                case "open":
                    return args.length == 2;
                case "set":
                    double amount = 0;
                    // try_parse takes an empty word as zero, and "nan" as a number.
                    return args.length == 3 && args[2] != ""
                        && double.try_parse (args[2], out amount) && amount.is_finite ();
                case "run":
                    return args.length == 3;
                case "history":
                    return args.length == 1 || (args.length == 2
                        && (word == "--json" || word == "-j"));
                case "dismiss":
                    return args.length == 1 || (args.length == 2
                        && (word == "--all" || word == "-a"));
                case "dnd":
                    return args.length == 1 || (args.length == 2
                        && (word == "on" || word == "off" || word == "status"));
                default:
                    return false;
            }
        }

        // One line for each notification, or all of it as JSON for other programs.
        public static string format_history (Json.Array history, bool json) {
            if (json) {
                var node = new Json.Node (Json.NodeType.ARRAY);
                node.set_array (history);
                return Json.to_string (node, true) + "\n";
            }
            var text = new StringBuilder ();
            foreach (var node in history.get_elements ()) {
                var item = node.get_object ();
                var body = item.get_string_member ("body");
                text.append_printf ("%s  %s: %s%s\n", item.get_string_member ("time"),
                    item.get_string_member ("app"), item.get_string_member ("summary"),
                    body == "" ? "" : " - " + body);
            }
            return text.str;
        }
    }
}
