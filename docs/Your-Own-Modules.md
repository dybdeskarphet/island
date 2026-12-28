Define a module under `modules` with a name of your own, then use that name in `idle`,
`expanded` or another module's `opens`:

```json
{
  "expanded": ["updates"],
  "modules": {
    "updates": { "icon": "⬆", "title": "Updates", "exec": "~/bin/count-updates", "interval": 600 }
  }
}
```

`"type"` is `tile` (the default), `slider`, `list` or `icons`.

## Commands

`exec` runs in `/bin/sh`, and each line it prints updates the module.

- With `interval` (seconds), it runs again that long after it ends.
- Without it, it runs once, or keeps updating for as long as it keeps running.
- It runs only while the module is on screen, unless the module has an
  [alert](Popups-and-Alerts).
- After a click or scroll command finishes, `exec` is run again.
- From a command that prints more than ten times a second, only the newest line is shown.

A command that stays running and prints only when something changes is the cheapest and the
quickest: nothing is started over and over, and the module changes at once.

```json
"downloads": {
  "exec": "inotifywait -mq -e create,delete --format . ~/Downloads | while read -r _; do ls ~/Downloads | wc -l; done",
  "interval": 5
}
```

Here `interval` only starts the command again should it end. Such a command should print the
current state when it starts, or the module stays empty until the first change. (`inotifywait` is
in `inotify-tools`.)

## What a command prints

Plain text, or a line of JSON much like waybar's:

```json
{ "text": "92°C", "class": "critical", "value": 92, "active": true, "alert": true }
```

| Field | Effect |
|---|---|
| `text` | Replaces `{}` in the module's texts |
| `value` | Fills the bar or slider |
| `state` | Picks the entry of `states`; without it the text does. Also becomes a CSS class |
| `class` | CSS classes |
| `icon`, `title`, `subtitle`, `image` | Set these directly |
| `active` | Lights the tile up |
| `visible` | `false` leaves the module out |
| `alert` | `true` raises the module's alert |

Any other field can be used in a text by its name, as `{name}`.

## Tile

A card: an `icon` (or `image`), a `value` drawn as a bar, a `title`, a `subtitle` and `buttons`,
all optional. A tile with only an `exec` shows the text.

| Key | Meaning |
|---|---|
| `states` | Each entry may set any of the above, a `class`, the click commands, or `"hidden": true` |
| `icons` | A list from empty to full, picked by the value between `min` and `max` |
| `parts` | The order of the card, by default `["icon", "bar", "text", "buttons"]`. Leave one out to drop it. `meter` in place of `bar` puts the bar under the text |
| `wrap` | How many lines the subtitle may take |
| `buttons` | Small buttons. Each has an `icon` or `title`, may have `states`, and runs `on-click` or asks the source for `action` |
| `layout` | `column` puts the icon above the text, `row` beside it. By default tiles one cell wide or more than one high use `column` |

An icon is any symbol your fonts have, or an icon theme name ending in `-symbolic`.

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

## Slider

A thick pill to drag or scroll. `exec` prints the position, and `on-change` gets it in place of
`{}`. `min` and `max` set the range, and `step` how far one notch of the wheel moves it, a
twentieth of the range unless set. It takes the full width unless sized, and stands upright when
it has more rows than columns.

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
{ "items": [ { "id": "61", "title": "Speakers", "active": true } ] }
```

Picking a row runs `on-click` with the row's `id` in `$ISLAND_ID`. Quote it: names such as a
network's are chosen by strangers.

```json
"my-output": { "size": [3, 1], "title": "Audio output", "opens": ["my-outputs"] },
"my-outputs": {
  "type": "list",
  "exec": "~/bin/list-outputs",
  "on-click": "wpctl set-default \"$ISLAND_ID\""
}
```

A list may have a `title`, `buttons`, an `empty` text and a `max-height` past which it scrolls.
On a page the title and buttons sit beside the back button. A row may carry a `subtitle`,
`icon`, `note`, `image` and `buttons` of its own, and `"dismissible": true` for an ×.

## Icons

The same rows as a line of small buttons, each showing its `image` or `icon`, and its `title` on
hover.

```json
"apps": { "type": "icons", "exec": "~/bin/list-apps", "on-click": "~/bin/focus \"$ISLAND_ID\"" }
```

`on-right-click` is the same for the other button. `row` and `parts` work as in a list.
