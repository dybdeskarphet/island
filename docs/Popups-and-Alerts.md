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
in `idle` or `expanded`. `battery` and `temperature` come with it; `"alert": false` turns that
off. When it prints `"alert": true`, the text pops up in the pill and an icon
stays until it prints something without it. While the island is open, the text has its own box
at the top instead.

```json
"heat": {
  "exec": "~/bin/heat.sh",
  "interval": 5,
  "alert": { "icon": "🌡", "title": "Hot", "subtitle": "{}", "duration-ms": 4000 }
}
```

The `alert` object takes the same card settings as `popup`. `"alert": true` uses the defaults. A hidden island only comes out for class `critical`, unless
`show-when-hidden` says otherwise.
