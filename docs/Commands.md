`island` starts the island. While it runs, the same program controls it:

| Command | What it does |
|---|---|
| `island toggle` | Open or close |
| `island show` | Bring a hidden island out for a moment, without opening it |
| `island open <module>` | Open on a page, such as `notification-list` |
| `island set <module> <value>` | Move a value: `50`, `+5` or `-5` |
| `island run <module> <action>` | What a click would do, such as `run volume toggle` |
| `island history [--json]` | Past notifications, newest first |
| `island dismiss [--all]` | Dismiss the latest notification, or all |
| `island dnd [on\|off\|status]` | Do not disturb. Without a word it switches |
| `island quit` | Stop the island |
| `island version`, `island help` | |

`show` is for [`auto-hide`](Configuration#where-and-when): the closed pill stays for `show-ms`,
on the screen in use, unless the pointer is on it.

`set` and `run` work on any module that has a `source`; [Sources](Sources-and-Pages) lists what
each can do. `set` stays within the module's `min` and `max` (0 and 100), and shows the module's
popup even when the value is already at a limit.

## Keybinds

In niri's config:

```kdl
binds {
    Mod+Space { spawn "island" "dismiss"; }
    Mod+I { spawn "island" "show"; }
    Mod+B { spawn "island" "open" "notification-list"; }
    Mod+Shift+B { spawn "island" "dnd"; }

    XF86AudioRaiseVolume allow-when-locked=true { spawn "island" "set" "volume" "+5"; }
    XF86AudioLowerVolume allow-when-locked=true { spawn "island" "set" "volume" "-5"; }
    XF86AudioMute allow-when-locked=true { spawn "island" "run" "volume" "toggle"; }
    XF86AudioMicMute allow-when-locked=true { spawn "island" "run" "microphone" "toggle"; }
    XF86MonBrightnessUp allow-when-locked=true { spawn "island" "set" "brightness" "+5"; }
    XF86MonBrightnessDown allow-when-locked=true { spawn "island" "set" "brightness" "-5"; }
    XF86AudioPlay allow-when-locked=true { spawn "island" "run" "media" "play-pause"; }
}
```
