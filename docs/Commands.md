```sh
island toggle                        # open or close
island open notification-list        # open on a page
island set volume +5                 # move a value: 50, +5 or -5
island run volume toggle             # what a click would do
island history [--json]              # past notifications, newest first
island dismiss [--all]               # the latest notification, or all
island dnd [on|off|status]           # do not disturb; without a word it switches
island quit
```

`set` and `run` take any module with a `source`; [Sources](Sources-and-Pages) lists what each can
do. `set` stays within the module's `min` and `max` (0 to 100), and shows the module's popup even
when the value is already at the limit.

In niri's keybinds:

```kdl
Mod+Space { spawn "island" "dismiss"; }
Mod+B { spawn "island" "open" "notification-list"; }
Mod+Shift+B { spawn "island" "dnd"; }

XF86AudioRaiseVolume allow-when-locked=true { spawn "island" "set" "volume" "+5"; }
XF86AudioLowerVolume allow-when-locked=true { spawn "island" "set" "volume" "-5"; }
XF86AudioMute allow-when-locked=true { spawn "island" "run" "volume" "toggle"; }
XF86AudioMicMute allow-when-locked=true { spawn "island" "run" "microphone" "toggle"; }
XF86MonBrightnessUp allow-when-locked=true { spawn "island" "set" "brightness" "+5"; }
XF86MonBrightnessDown allow-when-locked=true { spawn "island" "set" "brightness" "-5"; }
XF86AudioPlay allow-when-locked=true { spawn "island" "run" "media" "play-pause"; }
```
