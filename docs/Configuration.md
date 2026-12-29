Settings are in `~/.config/island/config.json` and extra CSS in `~/.config/island/style.css`.
Neither file has to exist, and both reload when saved. A value the island can't use is logged and
the default taken instead; a `config.json` that isn't valid JSON changes nothing until it is.

```json
{
  "auto-hide": true,
  "idle": ["workspaces", "clock", "unread"],
  "modules": { "clock": { "format": "%H:%M:%S" } }
}
```

## What it shows

| Key | Default | Meaning |
|---|---|---|
| `idle` | `["workspaces", "clock", "tray", "unread", "quiet"]` | Modules in the closed pill, in this order |
| `expanded` | `["clock", "date", "media", "volume", "brightness", "microphone", "output", "notifications", "dnd", "tray", "title"]` | Modules of the open island, placed into a grid in this order |
| `modules` | `{}` | Settings of [built-in modules](Modules), and [your own](Your-Own-Modules) |
| `popups` | `["volume", "brightness", "microphone", "media", "battery", "bluetooth", "wifi"]` | Modules that [show briefly](Popups-and-Alerts) when they change. `[]` turns that off |
| `popup-ms` | `1500` | How long those popups stay |

## The grid

| Key | Default | Meaning |
|---|---|---|
| `columns` | `4` | Cells across |
| `cell-size` | `76` | The side of a cell |
| `gap` | `8` | The space between cells |
| `fill-pages` | `false` | Pages keep the height of the first page instead of fitting their content |

## Where and when

| Key | Default | Meaning |
|---|---|---|
| `monitors` | `[]` | Screens to use, such as `["eDP-1"]`. Empty means all |
| `margin-top` | `6` | Gap above the pill |
| `auto-hide` | `false` | Hide until the pointer touches the top centre of the screen |
| `show-when-empty` | `true` | With `auto-hide`, stay out on a screen with no window |
| `hotspot-width`, `hotspot-height` | `0`, `2` | Size of the strip that brings it back. Width `0` is the pill's width |
| `hide-delay-ms` | `600` | How long before it hides again |
| `show-ms` | `2000` | How long [`island show`](Commands) keeps a hidden island out |
| `close-delay-ms` | `500` | An open island closes this long after the pointer leaves. `0` keeps it open |

## Looks

| Key | Default | Meaning |
|---|---|---|
| `popup-width` | `420` | How wide a popup may grow before its text ends in `…` |
| `icon-theme` | `"Adwaita"` | Theme of `-symbolic` icons, or the system's if it isn't installed. `""` takes the system's, which costs about 8 MB with a large one. Application icons always come from the system's |
| `blur` | `true` | Blur what is behind the island, where the compositor can (niri 26.04) |
| `blur-corner`, `blur-corner-open` | `12`, `18` | How round the blurred shape is, closed and open. Keep them equal to `border-radius` of `.pill` |
| `animation` | `{"stiffness": 300, "damping": 26}` | The spring |
| `backlight` | the first found | The screen `brightness` controls, a name under `/sys/class/backlight` |

Colours, sizes and fonts are CSS: see [Styling](Styling).

## Words and languages

Every word the island shows comes from a module's settings, so any can be translated or renamed.
The built-in ones are in
[`data/presets.json`](https://github.com/dybdeskarphet/island/blob/main/data/presets.json). Give
only what differs, however deep it is:

```json
"modules": {
  "wifi": {
    "title": "Kablosuz",
    "states": { "off": { "subtitle": "Kapalı" } },
    "popup": { "words": { "event": { "connected": "Bağlandı", "disconnected": "Koptu" } } }
  },
  "wifi-list": {
    "sections": { "saved": "Ağlarım" },
    "row": { "states": { "connecting": { "subtitle": "Bağlanıyor…" } } }
  },
  "notification": { "open-title": "Aç" }
}
```

- A list such as `buttons` is replaced whole: to rename "Forget", give that state's button again,
  with its `action`.
- `words` puts a name to a code that a source or your command reports: by the field's name, then
  the code. `{event}` of `wifi` and `bluetooth` is `connected` or `disconnected`.
- Sizes such as "1.2 GiB", and the names in the calendar and `date`, follow your system's
  language. Messages of the `island` command and the log are in English.
