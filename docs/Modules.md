A module is named in `idle` (the closed pill) or `expanded` (the open island), and set up under
`modules.<name>` in [`config.json`](Configuration).

## Built in

| Module | Size | What it is |
|---|---|---|
| `clock` | 2×1 | The time. A click opens the calendar |
| `date` | 2×1 | The date |
| `calendar` | full width | A month, with [your events](#calendar-events) |
| `title` | full width | Title of the window on this screen |
| `workspaces` | full width | A dot for each workspace |
| `wifi` | 2×1 | Wi-Fi through iwd, or the cable. A click opens the networks |
| `bluetooth` | 2×1 | What is connected. A click opens the devices |
| `battery` | 1×1 | Popup on plugging in or out, alert when low. A click shows its health |
| `cpu`, `memory` | 1×1 | How busy each is. A click lists what uses the most |
| `gpu` | 1×1 | A click shows video memory, power and clock. Needs a driver that reports them, such as amdgpu |
| `temperature` | 1×1 | One [sensor](Sources-and-Pages#settings), with an alert when hot. A click shows all |
| `disk` | 1×1 | How full `/` is. A click shows every disk |
| `volume` | full width | Slider for the default speaker |
| `brightness` | full width | Slider for the laptop screen |
| `microphone` | 1×1 | A click mutes or unmutes |
| `media` | full width | What is playing, with controls. Hidden without a player |
| `output` | 3×1 | The current speaker. A click opens the list of them |
| `notifications` | 3×1 | How many there are. A click opens the history |
| `dnd` | 1×1 | Do not disturb |
| `tray` | full width | [Tray icons](#tray) |
| `unread`, `quiet` | in the pill | Show while something is unread, or while do not disturb is on |

`mic-use` and `screen-share` are [alerts](Popups-and-Alerts) that run without being placed.

All but the first five are written in
[`data/presets.json`](https://github.com/dybdeskarphet/island/blob/main/data/presets.json) with
the same blocks [your own](Your-Own-Modules) use. Your keys are laid over a preset's, so
`"volume": { "step": 2 }` changes only the step. Give one your own `exec` or `source` and it
replaces the preset.

## The grid

The open island is a grid of square cells, filled left to right and then down, in the order of
`expanded`. Every tile keeps its size: nothing is moved or stretched to fill a gap, so choose the
order and sizes so that your rows add up to `columns`. A hidden module, such as `media` with
nothing playing, takes no cells. An island taller than its screen scrolls; to make it wider
instead, raise `columns` and give the full-width modules a `size`.

## Settings of any module

| Key | Meaning |
|---|---|
| `size` | Columns and rows, such as `[2, 1]` |
| `class` | Extra CSS classes, a string or a list |
| `on-click`, `on-right-click`, `on-scroll-up`, `on-scroll-down` | Shell commands |
| `opens` | Modules to show on a new page when clicked, if there is no `on-click`. `[]` removes a module's page, such as the clock's calendar |
| `fill` | On a module of a page: `true` gives the page the full height, `false` fits it, whatever `fill-pages` says |
| `format` | `clock` and `date`: a time format such as `%H:%M` |
| `max-chars` | `title`: the longest it may be in the closed pill |
| `allow`, `deny` | `media`: the players to show, in order of preference, or to hide, such as `["firefox"]` |

Sliders, lists and the calendar take clicks of their own, so `opens` does nothing on them.

## Tray

`tray` holds the icons of applications, in the closed pill and in the open island. Left click runs
an application's action, or opens its menu if that is all it has; right click opens the menu;
middle click and scrolling are passed on. An empty tray takes no room.

The menu is a list page, `tray-menu`, with the same `row` settings as any
[list](Sources-and-Pages#pages). While another bar holds the tray, such as waybar, the island
shows the same icons through it, and takes over when it quits. `"show-passive": true` also shows
icons that ask to be left out.

## Calendar events

Give `calendar` a command, and it marks the days that have events and lists those of the day you
pick. Nothing runs while the calendar is closed.

```json
"calendar": { "exec": "~/bin/events.sh", "empty": "Nothing planned" }
```

The command prints one line of JSON, a row for each event:

```json
{"items": [{"date": "2026-12-31", "title": "Dinner", "subtitle": "19:00"}]}
```

A row takes what any [list](Your-Own-Modules#list) row does, such as `icon` and `buttons`, and
the module takes a list's `row`, `on-click` and `max-height`.
