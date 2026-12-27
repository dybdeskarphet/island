# Island

A Dynamic Island style bar for niri.

```sh
nix run                                                            # start it
gapplication action io.github.dybdeskarphet.island toggle          # open or close, for keybinds
```

Settings are in `~/.config/island/config.json` and extra CSS in `~/.config/island/style.css`.
Both reload on save.

## Settings

| Key | Default | Meaning |
|---|---|---|
| `idle` | `["workspaces", "clock"]` | Modules in the closed pill |
| `expanded` | `[["clock", "date"], ["title"]]` | Rows of modules in the open island, one box each |
| `modules` | `{}` | Settings of built-in modules, and your own modules |
| `monitors` | `[]` | Screens to use, such as `["eDP-1"]`. Empty means all |
| `margin-top` | `6` | Gap above the pill |
| `auto-hide` | `false` | Hide until the pointer touches the top centre |
| `show-when-empty` | `true` | With `auto-hide`, stay out on a screen with no window |
| `hotspot-width`, `hotspot-height` | `0`, `2` | Size of the reveal strip. Width `0` is the pill's width |
| `hide-delay-ms` | `600` | How long before it hides again |
| `close-delay-ms` | `500` | An open island closes this long after the pointer leaves. `0` turns it off |
| `animation` | `{"stiffness": 300, "damping": 26}` | The spring |

## Modules

Built in: `workspaces`, `clock`, `date`, `title`.

Any module takes these under `modules.<name>`:

- `class`: extra CSS classes, a string or a list
- `on-click`, `on-right-click`, `on-scroll-up`, `on-scroll-down`: shell commands
- `format`: for `clock` and `date`, a time format such as `%H:%M`

## Your own modules

Give a module a `type`, then use its name in `idle` or `expanded`.

```json
{
  "modules": {
    "niri-modes": {
      "type": "row",
      "children": [
        { "type": "button", "label": "Immersive",
          "on-click": "niri msg action load-config-file --path ~/.config/niri/src/modes/immersive.kdl" }
      ]
    },
    "mic": {
      "type": "toggle",
      "label": "Mic muted",
      "exec": "wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED && echo on || echo off",
      "on-change": "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
    }
  },
  "expanded": [["clock"], ["niri-modes", "mic"]]
}
```

| Type | Uses |
|---|---|
| `label` | `label`, or `exec` with `format`. Hidden when the command prints nothing |
| `button` | `label` or `exec`, and `on-click` |
| `toggle` | `label`, `exec` for the state, `on-change` where `{}` becomes `on` or `off` |
| `slider` | `exec` for the position, `min`, `max`, `on-change` where `{}` becomes the number |
| `row`, `column` | `children`, a list of the above |

### Commands

`exec` runs in `/bin/sh`. Each line it prints updates the module.

- With `interval` (seconds), it runs again after that long.
- Without it, the command runs once, or keeps updating for as long as it keeps printing.
- It only runs while the module is on screen.
- After a click or scroll command finishes, `exec` is run again.

A line is plain text or JSON like waybar's:

```json
{ "text": "92°C", "class": "critical", "value": 92, "active": true, "alert": true }
```

In `format`, `{}` is replaced by the text.

### Alerts

Add `alert` to a module of your own that has `exec`. It then runs all the time, even if it isn't
in `idle` or `expanded`. When it prints `"alert": true`, the text pops up in the pill and an icon
stays until it prints something without it. While the island is open, the text has its own box
at the top instead.

```json
"heat": {
  "type": "label",
  "exec": "~/bin/heat.sh",
  "interval": 5,
  "alert": { "icon": "🌡", "duration-ms": 4000, "show-when-hidden": true }
}
```

`"alert": true` uses the defaults. A hidden island only comes out for class `critical`, unless
`show-when-hidden` says otherwise.

## Styling

| Selector | What |
|---|---|
| `window.island.is-idle`, `.is-activity`, `.is-expanded`, `.is-hidden`, `.empty` | State of the island |
| `.pill`, `.idle`, `.activity`, `.expanded`, `.row` | The shape and its views |
| `.tile`, `.tile.<name>`, `.banner` | The box around a module or an alert |
| `.module`, `.<name>`, `.<type>`, your `class` | Modules |
| `.warning`, `.critical`, or any `class` a command prints | Command state |
| `.alerts`, `.alert-icon`, `.alert-text` | Alerts |
| `.dot`, `.dot.active`, `.dot.focused`, `.dot.urgent` | Workspaces |

The default look and its colour names are in `data/style.css`.
