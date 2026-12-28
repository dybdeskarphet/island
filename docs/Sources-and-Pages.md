Instead of `exec`, a module can take live data from the program itself with `source`.

| `source` | Value or state | `action` |
|---|---|---|
| `volume` | percent, `on` or `muted` | `toggle` |
| `microphone` | percent, `live` or `muted` | `toggle` |
| `mic-use` | how many programs are listening, `on` or `off`, and `{app}` | |
| `screen-share` | how many shares, `on` or `off`, and `{app}` where niri knows it | |
| `outputs` | the speaker's name, and a row for each speaker | rows pick a speaker |
| `brightness` | percent | |
| `media` | title, artist, cover, `playing` or `paused` | `play-pause`, `next`, `previous` |
| `notifications` | `{count}`, `unread`, `read` or `none`, and a row each | rows open theirs, `clear` |
| `tray` | how many icons, and a row each | `pick`, `menu`, rows of `icons` |
| `tray-menu` | the menu last opened, a row each entry | rows pick an entry |
| `dnd` | `on` or `off` | `toggle` |
| `wifi` | the network's name, `off`, `on`, `connected` or `wired`, a row each network | `toggle`, `scan`, rows connect |
| `bluetooth` | names connected, `off`, `on` or `connected`, a row each device | `toggle`, `scan`, rows connect |
| `battery` | percent, `charging`, `discharging` or `plugged`, and what is left: `{time}` as `1:05`, `{hours}`, `{minutes}` | |
| `cpu`, `gpu` | percent, `normal`, `warning` or `critical` | |
| `processes` | `{busy}`, `{load}`, `{used}`, `{total}`, a row each program | |
| `sensors` | a row each temperature | |
| `mounts` | a row each filesystem | |
| `memory`, `disk` | the same, and `{used}`, `{free}`, `{total}` | |
| `temperature` | degrees Celsius, the same three | |

`cpu`, `gpu`, `memory`, `temperature` and `disk` are read every few seconds, and only while shown
or set to alert. The others send word of changes, so nothing asks them.

With the built-in settings, an island that is closed reads one thing: the temperature, for its
alert. `"alert": false` on `temperature` ends that. The clock wakes once a minute, or once a
second if its `format` shows seconds. Each takes:

`mic-use` and `screen-share` come from WirePlumber's and niri's events, so they cost nothing
while nobody uses either. Recording what is played, as visualisers and volume meters do, is not
listening. A screen recorder that never asks for only the changed parts of the screen, such as a
screenshot tool, is not a share to niri.

| Key | For | Meaning |
|---|---|---|
| `interval` | the polled ones | Seconds between readings. `temperature` 10; `cpu`, `gpu`, `processes` 3; `memory`, `sensors` 5; `disk`, `mounts` 60 |
| `warning`, `critical` | those and `battery` | Where the levels start. For the battery, percent left |
| `sensor` | `temperature` | Required: a driver's name as in `/sys/class/hwmon/*/name`, such as `k10temp` or `coretemp`, or a file in thousandths of a degree |
| `path` | `disk`, `gpu` | The filesystem, or the file holding the card's percentage |

```json
"home": { "source": "disk", "path": "/home", "size": [1, 1], "title": "{value}%" }
```

The pages behind the built-in tiles are lists, `cpu-list` and so on in
[`data/presets.json`](https://github.com/dybdeskarphet/island/blob/main/data/presets.json). Change one, or point a tile's `opens` at your own.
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
| `max-height` | How tall the rows may get before they scroll. On a page they may also use all of the first page's height |
| `keep-height` | `true` for rows that come and go by themselves, so the island doesn't bob. `cpu-list` and `memory-list` have it |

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
