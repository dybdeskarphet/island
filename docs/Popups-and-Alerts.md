## Popups

A module named in `popups` shows briefly in the pill when it changes: when the `"key"` it prints
differs, or else its text. A popup is the same card as a tile, and `modules.<name>.popup` sets
what is on it, on top of the module's own settings:

```json
"volume": {
  "popup": { "title": "{value}%", "value": "{value}", "parts": ["icon", "bar"],
             "duration-ms": 800, "show-when-hidden": true }
}
```

## Alerts

Add `alert` to a module that has `exec` or `source`. It then runs all the time, even if it isn't
in `idle` or `expanded`. `battery`, `temperature`, `mic-use` and `screen-share` come with it;
`"alert": false` turns that off. When it prints `"alert": true`, the text pops up in the pill and an icon
stays until it prints something without it. While the island is open, the text has its own box
at the top instead.

```json
"heat": {
  "exec": "~/bin/heat.sh",
  "interval": 5,
  "alert": { "icon": "🌡", "title": "Hot", "subtitle": "{}", "duration-ms": 4000 }
}
```

### Your own limits

Give the `alert` object a limit and it decides when the alert is up, on any module that has
`exec` or `source`:

| Setting | The alert is up while |
|---|---|
| `"above": 80` | the value is 80 or more |
| `"below": 15` | the value is 15 or less |
| `"is": "disconnected"` | the state, or else the text, is that word (or one of a list) |

Limits given together must all hold. They replace the source's own verdict.

```json
"memory": {
  "alert": { "above": 80, "title": "Memory is at {value}%", "class": "loud", "duration-ms": 0 }
},
"download": {
  "exec": "~/bin/download-rate.sh",
  "interval": 5,
  "alert": { "above": 8, "title": "Downloading {} MB/s", "level": "warning",
             "show-when-hidden": true }
}
```

A command prints a number, or JSON with `"value"` or `"state"`.

- `"level"`: `critical` (the default, red) or `warning` (yellow).
- `"duration-ms": 0`: the popup stays until the condition ends or you open the island.
- `"class": "loud"`: a solid red card. Any other class is yours to style in `style.css`.
- `"margin"`: how far back past the limit the value must go to end the alert, so one hovering at
  the limit doesn't alert again and again. By default 3% of the limit.

A module with an alert is read all the time, at its `"interval"`. Every reading of an `exec`
starts your command (one that [stays running](Your-Own-Modules#commands) avoids that), so pick the longest interval you can live with: a small one cost 8 ms of CPU
a run here, which is 240 ms in 30 s at `1` and 40 ms at `5`. Nothing else in an idle island wakes
on a timer but the clock.

### Looks and behaviour

The `alert` object takes the same card settings as `popup`. `"alert": true` uses the defaults. A hidden island only comes out for class `critical`, unless
`show-when-hidden` says otherwise.
