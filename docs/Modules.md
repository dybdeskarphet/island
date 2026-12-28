The open island is a grid of square cells. Each module is a tile covering `"size": [columns, rows]`
cells. They are placed in the order of `expanded`, left to right and then down, and each keeps its
size. Nothing is moved or stretched to fill a gap: if a row has two cells left and the next tile
needs three, those two stay empty. Choose the order and the sizes so that your rows add up to
`columns`. A hidden module, such as `media` with nothing playing, takes no cells, so the ones
after it move up. An island taller than its screen scrolls. To make it wider instead, raise
`columns`, and give modules that fill the width, such as `volume`, a `size`.

Built in:

| Module | Default size | |
|---|---|---|
| `clock` | 2×1 | A click opens the calendar |
| `date` | 2×1 | |
| `calendar` | full width | |
| `title` | full width | Title of the window on this screen |
| `workspaces` | full width | |

Ready-made from the same blocks as your own, in [`data/presets.json`](https://github.com/dybdeskarphet/island/blob/main/data/presets.json):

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
| `notification` | | Not a tile: how [notifications](Notifications) look and behave |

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
- `fill`: on a module that sits on a page, `true` gives that page the full height, `false` fits it,
  whatever `fill-pages` says
- `format`: for `clock` and `date`, a time format such as `%H:%M`
- `max-chars`: for `title`, the longest it may be in the closed pill

## Tray

`tray` holds the icons applications put in the system tray, in the closed pill and in the open
island. Left click runs the application's action, or opens its menu if that is all it has. Right
click opens the menu, and middle click and scrolling are passed on. An empty tray takes no room.

The menu is a list page, `tray-menu`, with the same `row` settings as any list. While another bar
keeps the tray, such as waybar, the island shows the same icons through it, and takes over when it
quits. `"show-passive": true` also shows icons that ask to be left out.

## Calendar events

Give `calendar` a command and it marks the days that have events and lists those of the day you
pick. Nothing runs while the calendar is closed.

```json
"calendar": { "exec": "~/bin/events.sh", "empty": "Nothing planned" }
```

The command prints one line of JSON with a row for each event:

```json
{"items": [{"date": "2026-12-31", "title": "Dinner", "subtitle": "19:00"}]}
```

A row takes what any list row does, such as `icon` and `buttons`, and the module takes a list's
`row`, `on-click` and `max-height`.
