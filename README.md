# Island

A Dynamic Island style bar for niri.

```sh
nix run                              # start it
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

Settings are in `~/.config/island/config.json` and extra CSS in `~/.config/island/style.css`.
Both reload on save.

## Settings

| Key | Default | Meaning |
|---|---|---|
| `idle` | `["workspaces", "clock", "unread", "quiet"]` | Modules in the closed pill |
| `expanded` | `["clock", "date", "media", "volume", "brightness", "microphone", "output", "notifications", "dnd", "title"]` | Modules of the open island, placed into a grid in this order |
| `columns`, `cell-size`, `gap` | `4`, `76`, `8` | The grid: how many cells across, their side and the space between |
| `popups` | `["volume", "brightness", "microphone", "media", "battery", "bluetooth", "wifi"]` | Modules that show briefly in the pill when they change. `[]` turns that off |
| `popup-ms` | `1500` | How long those popups stay |
| `popup-width` | `420` | How wide a popup may grow before its text ends in `…` |
| `icon-theme` | `"Adwaita"` | Theme of `-symbolic` icons, or the system's if it isn't installed. `""` takes the system's, which costs about 8 MB with a large one. Application icons always come from the system's |
| `blur` | `true` | Blur what is behind the island, on compositors with `ext-background-effect` (niri 26.04 has it) |
| `blur-corner`, `blur-corner-open` | `18`, `24` | How round the blurred shape is, closed and open. Match `border-radius` of `.pill` |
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
| `wifi` | 2×1 | Wi-Fi through iwd, or the cable. A click opens the networks: connect, password, scan, power |
| `bluetooth` | 2×1 | What is connected. A click opens the devices: connect, pair, scan, power |
| `battery` | 1×1 | Popup on plugging in or out, alert when low. A click shows its health and use |
| `cpu`, `memory` | 1×1 | How busy each is. A click lists what uses the most |
| `gpu` | 1×1 | With video memory, power and clock on its page. Needs a driver that says, such as amdgpu |
| `temperature` | 1×1 | One sensor's, named by `sensor`, with an alert when hot. A click shows every sensor |
| `disk` | 1×1 | How full `/` is. A click shows every disk |
| `volume` | full width | Slider for the default speaker |
| `brightness` | full width | Slider for the laptop screen |
| `microphone` | 1×1 | A click mutes or unmutes |
| `media` | full width | What is playing, with controls. Hidden with no player |
| `output` | 3×1 | Current speaker. A click opens `outputs` |
| `outputs` | full width | List of speakers to switch between |
| `back` | | Not a tile: the `icon` and `title` of the button that leaves a page |
| `notifications` | 3×1 | How many notifications there are. A click opens `notification-list` |
| `notification-list` | full width | The history, with a clear button |
| `dnd` | 1×1 | Do not disturb |
| `unread`, `quiet` | | For the closed pill: show while something is unread, or while do not disturb is on |
| `notification` | | Not a tile: how notifications look and behave, see below |

Your keys under `modules.<name>` are laid over a preset's, so `"volume": { "step": 2 }` only
changes the step. A preset you give your own `exec` or `source` is replaced. Their icons need a
Nerd Font.

`media` shows the first player that is playing. `"deny": ["firefox"]` hides players, and
`"allow": ["spotify", "mpv"]` shows only those, preferred in that order.

Any module takes these under `modules.<name>`:

- `size`: columns and rows
- `class`: extra CSS classes, a string or a list
- `on-click`, `on-right-click`, `on-scroll-up`, `on-scroll-down`: shell commands
- `opens`: names of modules to show on a new page when clicked, if there is no `on-click`.
  `[]` stops the clock from opening the calendar. A page's modules can open further pages.
  Sliders, lists and the calendar take clicks of their own, so it does nothing on them
- `format`: for `clock` and `date`, a time format such as `%H:%M`
- `max-chars`: for `title`, the longest it may be in the closed pill

## Your own modules

Define one under `modules`, then use its name in `idle`, `expanded` or another module's `opens`.
There are three types: `tile` (the default), `slider` and `list`.

### Tile

A tile is a card: an `icon` (or `image`), a `value` drawn as a bar, a `title`, a `subtitle` and
`buttons`, all optional. In any of the texts, `{}` is replaced by what `exec` prints and `{name}`
by the field of that name in its JSON.

- `states` lets the tile follow that output: each entry may set any of those, a `class`, the click
  commands, or `"hidden": true`.
- `icons` is a list from empty to full, picked by the value between `min` and `max`.
- `parts` orders the card, by default `["icon", "bar", "text", "buttons"]`. Leave one out to drop it.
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

### Sources

Instead of `exec`, a module can take live data from the program itself with `source`.

| `source` | Value or state | `action` |
|---|---|---|
| `volume` | percent, `on` or `muted` | `toggle` |
| `microphone` | percent, `live` or `muted` | `toggle` |
| `outputs` | the speaker's name, and a row for each speaker | rows pick a speaker |
| `brightness` | percent | |
| `media` | title, artist, cover, `playing` or `paused` | `play-pause`, `next`, `previous` |
| `notifications` | `{count}`, `unread`, `read` or `none`, and a row each | rows open theirs, `clear` |
| `dnd` | `on` or `off` | `toggle` |
| `wifi` | the network's name, `off`, `on`, `connected` or `wired`, a row each network | `toggle`, `scan`, rows connect |
| `bluetooth` | names connected, `off`, `on` or `connected`, a row each device | `toggle`, `scan`, rows connect |
| `battery` | percent, `charging`, `discharging` or `plugged`, and `{time}` left | |
| `cpu`, `gpu` | percent, `normal`, `warning` or `critical` | |
| `processes` | `{busy}`, `{load}`, `{used}`, `{total}`, a row each program | |
| `sensors` | a row each temperature | |
| `mounts` | a row each filesystem | |
| `memory`, `disk` | the same, and `{used}`, `{free}`, `{total}` | |
| `temperature` | degrees Celsius, the same three | |

`cpu`, `gpu`, `memory`, `temperature` and `disk` are read every few seconds, and only while shown
or set to alert. The others send word of changes. Each takes:

| Key | For | Meaning |
|---|---|---|
| `interval` | the polled ones | Seconds between readings |
| `warning`, `critical` | those and `battery` | Where the levels start. For the battery, percent left |
| `sensor` | `temperature` | Required: a driver's name as in `/sys/class/hwmon/*/name`, such as `k10temp` or `coretemp`, or a file in thousandths of a degree |
| `path` | `disk`, `gpu` | The filesystem, or the file holding the card's percentage |

```json
"home": { "source": "disk", "path": "/home", "size": [1, 1], "title": "{value}%" }
```

The pages behind the built-in tiles are lists, `cpu-list` and so on in
[`data/presets.json`](data/presets.json). Change one, or point a tile's `opens` at your own.
`opens: []` leaves a tile with no page. A list takes:

| Key | Meaning |
|---|---|
| `title`, `subtitle` | The heading. `subtitle` may use what the source reports, as in `"{used} of {total}"` |
| `buttons` | In the heading. Each may have `states`; `state-from` picks which reported value chooses one |
| `sections` | A heading for each `section` the rows name |
| `row` | Settings of every row: `parts`, `icon`, `image`, `title`, `subtitle`, `note`, and |
| `row.kinds` | the same by the row's `kind`, with `default` for the rest |
| `row.states` | the same by the row's `state`, and `buttons`, `class`, `buttons-shown`, `input`, `secret` |
| `on-click`, `on-input` | Commands, with `$ISLAND_ID` and `$ISLAND_INPUT` |

`parts` is any of `icon`, `text`, `note`, `bar`, `meter` (a bar under the text) and `buttons`.
`buttons-shown` is `on-click` or `on-right-click`. `input` is the placeholder of a text field
under the row. For example, to end a program from the processor page:

```json
"cpu-list": { "on-click": "kill $ISLAND_ID", "rows": 12 }
```

Wi-Fi needs [iwd](https://iwd.wiki.kernel.org), not NetworkManager, and that you may talk to it
(on NixOS, the `wheel` group). Right-click a saved network to forget it. A password field closes with its Cancel button,
Escape, choosing another network or leaving the page. Networks that need a
login name (802.1X) have to be set up with `iwctl` first.

Pairing from the island works for what needs no code, such as headphones and mice. For a keyboard
that asks for one, use `bluetoothctl` once.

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

A list can also have a `title`, `buttons`, an `empty` text, and a `max-height` past which it
scrolls. On a page the title and buttons sit beside the back button. A row may carry a `note`,
`image` and `buttons` of its own, and `"dismissible": true` for an ×.

### Commands

`exec` runs in `/bin/sh`. Each line it prints updates the module. From a command
that prints faster than ten times a second, only the newest line is shown.

- With `interval` (seconds), it runs again after that long.
- Without it, the command runs once, or keeps updating for as long as it keeps printing.
- It only runs while the module is on screen.
- After a click or scroll command finishes, `exec` is run again.

A line is plain text or JSON like waybar's:

```json
{ "text": "92°C", "class": "critical", "value": 92, "active": true, "alert": true }
```

The entry of `states` is picked by `"state"`, or else by the text. That name also becomes a CSS
class, on tiles, sliders and popups alike. A command may also print
`icon`, `title`, `subtitle` or `image` to set them itself, and `"visible": false` to leave the
island. A tile with only an `exec` shows the text.

### Notifications

The island is a notification daemon. While another one (mako, dunst) is running it waits, and takes
over when that one stops. History and do not disturb are kept in memory, as mako does: nothing is
written to disk, and both start empty after a restart.

Click a popup or a row to unfold its buttons, or to dismiss it if it has none; right-click or × to
dismiss. Open shows the application's window and runs its default action. A popup stays while the pointer is on it, a critical one comes back until you deal
with it, and while the island is open popups appear under the tiles.

`modules.notification` holds how they look and behave:

| Key | Default | Meaning |
|---|---|---|
| `enabled` | `true` | `false` leaves notifications to another daemon (from the next start) |
| `title`, `subtitle`, `note` | `{summary}`, `{body}`, `{app}` | May also use `{time}`. The note sits at the end of the first line |
| `icon` | a bell | Used when the notification brings no picture or app icon |
| `parts`, `wrap` | icon, text, bar, buttons; `2` | As for popups |
| `buttons-position` | `below` | `beside` puts the action buttons next to the text |
| `buttons-shown` | `on-click` | A click unfolds the action buttons, with an Open button for the default action. Without any, a click dismisses. `always` shows them and a click runs the default action |
| `duration-ms` | `5000` | How long popups stay when the application asks for no time |
| `critical-duration-ms` | `0` | The same for critical ones. `0` stays |
| `show-when-hidden` | `true` | Bring out a hidden island |
| `critical-while-dnd` | `true` | Critical ones pop up during do not disturb |
| `history` | `50` | How many are kept |
| `rules` | `[]` | Changes for some notifications |

A rule applies when everything in its `match` is equal (`app`, `desktop-entry`, `category`, or
`state` for the urgency), and may set any key above, `"popup": false` to only keep it in the
history, or `"ignore": true` to drop it:

```json
"notification": {
  "rules": [
    { "match": { "app": "niri" }, "ignore": true },
    { "match": { "app": "Screenshot" }, "duration-ms": 3000 }
  ]
}
```

A progress hint (`notify-send -h int:value:60`) draws a bar. Bold, italics and underlines in the body
are kept; other markup is removed.

### Popups

A module named in `popups` shows briefly in the pill when it changes: when the `"key"` it prints
differs, or else its text. A popup is the same card as a tile, and `modules.<name>.popup` sets
what is on it, on top of the module's own settings:

```json
"volume": {
  "popup": { "title": "{value}%", "value": "{value}", "parts": ["icon", "bar"],
             "duration-ms": 800, "show-when-hidden": true }
}
```

### Alerts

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

## Styling

The island is slightly see-through and blurred behind. niri needs nothing set up for that, but it
blurs only the wallpaper by default. To blur the windows under the island instead, at some GPU
cost, add this to niri's config:

```kdl
layer-rule {
    match namespace="^island$"
    background-effect {
        xray false
    }
}
```

For a solid island, set `"blur": false` and give `.pill`, `.tile` and `.entry` solid backgrounds.
`island_edge` is the colour of the faint line around modules.

| Selector | What |
|---|---|
| `window.island.is-idle`, `.is-activity`, `.is-expanded`, `.is-hidden`, `.empty` | State of the island |
| `.pill`, `.idle`, `.activity`, `.expanded`, `.grid`, `.page`, `.back` | The shape and its views |
| `.tile`, `.tile.<name>`, `.tile.clickable`, `.tile.active`, `.banner` | Boxes of the grid |
| `.symbol`, `.title-row`, `.note` | The circle or picture of a card, its first line and the remark on it |
| `.icon`, `.tile-title`, `.subtitle` | Parts of a tile |
| `.pill-slider`, `.pill-slider .fill`, `.card-bar` | Sliders and the bar in popups |
| `.image`, `.buttons button` | A tile's picture and buttons |
| `.module`, `.<name>`, `.<type>`, your `class` | Modules |
| `.warning`, `.critical`, a state's name, or any `class` a command prints | Command state |
| `.alerts`, `.alert-icon` | Alert icons in the closed pill |
| `.popup`, `.popup.<name>` | A popup |
| `.entry`, `.entry.active`, `.dismiss` | A list row and its × |
| `.list-title`, `.list-header`, `.page-header`, `.toast` | Headings, and popups inside the open island |
| `.popup.notification`, `.popup.<app-name>`, `.low`, `.normal`, `.critical` | Notifications |
| `.placeholder` | The text of an empty list |
| `.dot`, `.dot.active`, `.dot.focused`, `.dot.urgent` | Workspaces |

The default look and its colour names are in `data/style.css`.
