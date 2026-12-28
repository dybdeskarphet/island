Define one under `modules`, then use its name in `idle`, `expanded` or another module's `opens`.
There are three types: `tile` (the default), `slider` and `list`.

## Tile

A tile is a card: an `icon` (or `image`), a `value` drawn as a bar, a `title`, a `subtitle` and
`buttons`, all optional. In any of the texts, `{}` is replaced by what `exec` prints and `{name}`
by the field of that name in its JSON.

- `states` lets the tile follow that output: each entry may set any of those, a `class`, the click
  commands, or `"hidden": true`.
- `icons` is a list from empty to full, picked by the value between `min` and `max`.
- `parts` orders the card, by default `["icon", "bar", "text", "buttons"]`. Leave one out to drop it.
  `meter` in place of `bar` puts the bar under the text instead of beside it.
- `wrap` is how many lines the subtitle may take.
- `buttons` is a list of small buttons. Each has an `icon` or `title`, may have `states`, and runs
  `on-click` or asks the source for `action`.

```json
"niri-mode": {
  "exec": "cat \"$XDG_RUNTIME_DIR/niri-mode\" 2>/dev/null || echo normal",
  "states": {
    "normal":    { "icon": "▦", "title": "Normal",    "on-click": "my-mode immersive" },
    "immersive": { "icon": "⛶", "title": "Immersive", "on-click": "my-mode normal",
                   "class": "active" }
  }
}
```

`"layout": "column"` puts the icon above the text and `"row"` puts it beside. Without it, tiles one
cell wide or more than one high use `column`, and the rest `row`. An icon is any
symbol your fonts have, or an icon theme name ending in `-symbolic`.

## Slider

A thick pill to drag or scroll. `exec` prints the position, `on-change` gets it in place of `{}`,
and `min`, `max` set the range. `step` is how far one notch of the scroll wheel moves it, a
twentieth of the range unless set. It takes the full width unless sized, and stands upright when it
has more rows than columns.

```json
"volume": {
  "type": "slider",
  "icon": "🔊",
  "exec": "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{ print int($2 * 100) }'",
  "on-change": "wpctl set-volume @DEFAULT_AUDIO_SINK@ {}%"
}
```

## List

Rows made from what `exec` prints, on one line:

```json
{ "items": [ { "id": "61", "title": "Speakers", "subtitle": "", "icon": "", "active": true } ] }
```

Picking a row runs `on-click` with the row's `id` in `$ISLAND_ID`. Quote it: names such as a
network's are chosen by strangers.

```json
"output": { "size": [3, 1], "title": "Audio output", "opens": ["outputs"] },
"outputs": {
  "type": "list",
  "exec": "~/bin/list-outputs",
  "on-click": "wpctl set-default \"$ISLAND_ID\""
}
```

A list can also have a `title`, `buttons`, an `empty` text, and a `max-height` past which it
scrolls. On a page the title and buttons sit beside the back button. A row may carry a `note`,
`image` and `buttons` of its own, and `"dismissible": true` for an ×.

## Icons

The same rows as a line of small buttons, each showing its `image` or `icon` and its `title` on
hover.

```json
"apps": { "type": "icons", "exec": "~/bin/list-apps", "on-click": "~/bin/focus \"$ISLAND_ID\"" }
```

`on-right-click` is the same for the other button. `row` and `parts` work as in a list.

## Commands

`exec` runs in `/bin/sh`. Each line it prints updates the module. From a command
that prints faster than ten times a second, only the newest line is shown.

- With `interval` (seconds), it runs again that long after it ends.
- Without it, the command runs once, or keeps updating for as long as it keeps running.
- It only runs while the module is on screen.
- After a click or scroll command finishes, `exec` is run again.

A command that stays running and prints only when something changes is the cheapest and the
quickest: nothing is started over and over, and the module changes at once.

```json
"downloads": {
  "exec": "inotifywait -mq -e create,delete --format . ~/Downloads | while read -r _; do ls ~/Downloads | wc -l; done",
  "interval": 5
}
```

Here `interval` only starts the command again if it ever ends. Such a command should print the
current state when it starts, or the module stays empty until the first change. (`inotifywait` is
in `inotify-tools`.)

A line is plain text or JSON like waybar's:

```json
{ "text": "92°C", "class": "critical", "value": 92, "active": true, "alert": true }
```

The entry of `states` is picked by `"state"`, or else by the text. That name also becomes a CSS
class, on tiles, sliders and popups alike. A command may also print
`icon`, `title`, `subtitle` or `image` to set them itself, and `"visible": false` to leave the
island. A tile with only an `exec` shows the text.
