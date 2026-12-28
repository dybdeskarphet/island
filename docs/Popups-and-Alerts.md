The closed island speaks up in two ways. A **popup** says that something changed, and goes. An
**alert** says that something is wrong, and leaves an icon in the pill until it no longer is.

## Popups

A module named in `popups` shows briefly in the pill when it changes: when the `key` it reports
differs, or else its text. A popup is the same card as a tile, and `modules.<name>.popup` sets
what is on it, on top of the module's own settings:

```json
"volume": {
  "popup": { "title": "{value}%", "value": "{value}", "parts": ["icon", "bar"],
             "duration-ms": 800 }
}
```

## Alerts on your own limits

Give any module with an `exec` or `source` an `alert` with a limit:

```json
"memory": {
  "alert": { "above": 80, "title": "Memory is at {value}%" }
},
"download": {
  "exec": "~/bin/download-rate.sh",
  "interval": 5,
  "alert": { "above": 8, "title": "Downloading {} MB/s", "level": "warning",
             "show-when-hidden": true }
}
```

The module then runs all the time, even if it is in neither `idle` nor `expanded`.

| Limit | The alert is up while |
|---|---|
| `"above": 80` | the value is 80 or more |
| `"below": 15` | the value is 15 or less |
| `"is": "disconnected"` | the state, or else the text, is that word, or one of a list |

Limits given together must all hold. They replace what the source itself thinks is too much. A
command prints a number, or JSON with `value` or `state`.

## How loud

| Setting | Meaning |
|---|---|
| `level` | `critical` (the default, red) or `warning` (yellow) |
| `class` | `"loud"` is a solid red card. Any other class is yours to style |
| `duration-ms` | How long the popup shows. `0` keeps it until the alert ends or you open the island |
| `show-when-hidden` | Bring out an island hidden by `auto-hide`. By default only `critical` alerts do |

The `alert` object also takes the card settings of a popup, such as `icon`, `title`, `subtitle`
and `parts`. While the island is open, the text has its own box at the top.

## When the icon leaves

The icon stays as long as the condition holds. `duration-ms` does not remove it.

- With `above` or `below`, a value must go back past the limit by `margin` before the alert ends,
  so that one hovering at the limit doesn't alert again and again. By default 3% of the limit:
  `"above": 80` ends under 77.6, and with `"margin": 10` under 70.
- With `is`, it ends when the state is another.
- Without limits, a command decides: the alert is up while it prints `"alert": true`.

## Alerts that are built in

`battery`, `temperature`, `mic-use` and `screen-share` come with one; `"alert": false` turns it
off. To write your own without limits, let the command decide:

```json
"heat": {
  "exec": "~/bin/heat.sh",
  "interval": 5,
  "alert": { "icon": "🌡", "title": "Hot", "subtitle": "{}", "duration-ms": 4000 }
}
```

## What an alert costs

A module with an alert is read all the time. Every reading of an `exec` starts your command: one
run cost 8 ms of CPU on the machine it was measured on, which is 240 ms in 30 s at an `interval`
of 1 and 40 ms at 5. A command that [stays running](Your-Own-Modules#commands) costs nothing
between changes. Nothing else in an idle island wakes on a timer but the clock.
