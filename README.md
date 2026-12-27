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
| `expanded` | `["clock", "date", "media", "volume", "brightness", "microphone", "output", "title"]` | Modules of the open island, placed into a grid in this order |
| `columns`, `cell-size`, `gap` | `4`, `76`, `8` | The grid: how many cells across, their side and the space between |
| `popups` | `["volume", "brightness", "microphone", "media"]` | Modules that show briefly in the pill when they change. `[]` turns that off |
| `popup-ms` | `1500` | How long those popups stay |
| `backlight` | first found | Screen for `brightness`, a name under `/sys/class/backlight` |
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

The open island is a grid of square cells. Each module is a tile covering `"size": [columns, rows]`
cells, and goes into the first free space. Where cells would stay empty, the tiles beside them
stretch to fill them. Sliders only stretch along their length.

Built in:

| Module | Default size | |
|---|---|---|
| `clock` | 2×1 | A click opens the calendar |
| `date` | 2×1 | |
| `calendar` | full width | |
| `title` | full width | Title of the window on this screen |
| `workspaces` | full width | |

Ready-made from the same blocks as your own, in [`data/presets.json`](data/presets.json):

| Module | Default size | |
|---|---|---|
| `volume` | full width | Slider for the default speaker |
| `brightness` | full width | Slider for the laptop screen |
| `microphone` | 1×1 | A click mutes or unmutes |
| `media` | full width | What is playing, with controls. Hidden with no player |
| `output` | 3×1 | Current speaker. A click opens `outputs` |
| `outputs` | full width | List of speakers to switch between |

Your keys under `modules.<name>` are laid over a preset's, so `"volume": { "step": 2 }` only
changes the step. A preset you give your own `exec` or `source` is replaced. Their icons need a
Nerd Font.

Any module takes these under `modules.<name>`:

- `size`: columns and rows
- `class`: extra CSS classes, a string or a list
- `on-click`, `on-right-click`, `on-scroll-up`, `on-scroll-down`: shell commands
- `opens`: names of modules to show on a new page when clicked, if there is no `on-click`.
  `[]` stops the clock from opening the calendar. A page's modules can open further pages.
  Sliders, lists and the calendar take clicks of their own, so it does nothing on them
- `format`: for `clock` and `date`, a time format such as `%H:%M`

## Your own modules

Define one under `modules`, then use its name in `idle`, `expanded` or another module's `opens`.
There are three types: `tile` (the default), `slider` and `list`.

### Tile

A tile has an `icon`, a `title` and a `subtitle`, all optional. `{}` in them is replaced by what
`exec` prints. `states` lets the tile follow that output: each entry may set any of those, a
`class` and the click commands.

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

A tile can also have `image` (a picture file, shown instead of the icon) and `buttons`, a list of
small buttons. Each has an `icon`, may have `states`, and runs `on-click` or asks the source for
`action`.

### Sources

Instead of `exec`, a module can take live data from the program itself with `source`. Nothing is
polled.

| `source` | Value or state | `action` |
|---|---|---|
| `volume` | percent, `on` or `muted` | `toggle` |
| `microphone` | percent, `live` or `muted` | `toggle` |
| `outputs` | the speaker's name, and a row for each speaker | rows pick a speaker |
| `brightness` | percent | |
| `media` | title, artist, cover, `playing` or `paused` | `play-pause`, `next`, `previous` |

A slider with a `source` sets it when dragged, unless it has `on-change`.

### Slider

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

### List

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

The entry of `states` is picked by `"state"`, or else by the text. A command may also print
`icon`, `title`, `subtitle` or `image` to set them itself, and `"visible": false` to leave the
island. A tile with only an `exec` shows the text.

### Alerts

Add `alert` to a module of your own that has `exec`. It then runs all the time, even if it isn't
in `idle` or `expanded`. When it prints `"alert": true`, the text pops up in the pill and an icon
stays until it prints something without it. While the island is open, the text has its own box
at the top instead.

```json
"heat": {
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
| `.pill`, `.idle`, `.activity`, `.expanded`, `.grid`, `.page`, `.back` | The shape and its views |
| `.tile`, `.tile.<name>`, `.tile.clickable`, `.tile.active`, `.banner` | Boxes of the grid |
| `.icon`, `.tile-title`, `.subtitle` | Parts of a tile |
| `.pill-slider`, `.pill-slider .fill`, `.popup-bar` | Sliders and the bar in popups |
| `.image`, `.buttons button` | A tile's picture and buttons |
| `.entries button` | List rows |
| `.module`, `.<name>`, `.<type>`, your `class` | Modules |
| `.warning`, `.critical`, a state's name, or any `class` a command prints | Command state |
| `.alerts`, `.alert-icon`, `.alert-text` | Alerts |
| `.dot`, `.dot.active`, `.dot.focused`, `.dot.urgent` | Workspaces |

The default look and its colour names are in `data/style.css`.
