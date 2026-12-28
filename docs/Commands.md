```sh
island toggle                        # open or close
island open notification-list        # open on a page
island history [--json]              # past notifications, newest first
island dismiss [--all]               # the latest notification, or all
island dnd [on|off|status]           # do not disturb; without a word it switches
island quit
```

In niri's keybinds:

```kdl
Mod+Space { spawn "island" "dismiss"; }
Mod+B { spawn "island" "open" "notification-list"; }
Mod+Shift+B { spawn "island" "dnd"; }
```
