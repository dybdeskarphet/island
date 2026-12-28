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
| `blur-corner`, `blur-corner-open` | `12`, `18` | How round the blurred shape is, closed and open. Match `border-radius` of `.pill` |
| `backlight` | first found | Screen for `brightness`, a name under `/sys/class/backlight` |
| `modules` | `{}` | Settings of built-in modules, and your own modules |
| `monitors` | `[]` | Screens to use, such as `["eDP-1"]`. Empty means all |
| `margin-top` | `6` | Gap above the pill |
| `fill-pages` | `false` | Pages keep the height of the first page instead of fitting what is on them |
| `auto-hide` | `false` | Hide until the pointer touches the top centre |
| `show-when-empty` | `true` | With `auto-hide`, stay out on a screen with no window |
| `hotspot-width`, `hotspot-height` | `0`, `2` | Size of the reveal strip. Width `0` is the pill's width |
| `hide-delay-ms` | `600` | How long before it hides again |
| `close-delay-ms` | `500` | An open island closes this long after the pointer leaves. `0` turns it off |
| `animation` | `{"stiffness": 300, "damping": 26}` | The spring |
