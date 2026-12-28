The island is a notification daemon. While another one (mako, dunst) is running it waits, and
takes over when that one stops. History and do not disturb are kept in memory, as mako does:
nothing is written to disk, and both start empty after a restart.

## Using them

- Click a popup or a row to unfold its buttons, or to dismiss it if it has none. "Open" shows the
  application's window and runs its default action.
- Right-click or × dismisses.
- A popup stays while the pointer is on it. A critical one comes back until you deal with it.
- While the island is open, popups appear under the tiles.
- A progress hint (`notify-send -h int:value:60`) draws a bar.
- Bold, italics and underlines in the text are kept; other markup is removed. Very long text is
  cut off, and at most 8 buttons are shown.

The history is also on the `notifications` tile, and in `island history`.

## Settings

Under `modules.notification`:

| Key | Default | Meaning |
|---|---|---|
| `enabled` | `true` | `false` leaves notifications to another daemon |
| `history` | `50` | How many are kept, up to 500 |
| `duration-ms` | `5000` | How long popups stay when the application asks for no time |
| `critical-duration-ms` | `0` | The same for critical ones. `0` stays |
| `show-when-hidden` | `true` | Bring out a hidden island |
| `critical-while-dnd` | `true` | Critical ones pop up during do not disturb |
| `title`, `subtitle`, `note` | `{summary}`, `{body}`, `{app}` | What the card says. May also use `{time}` |
| `icon` | a bell | Used when the notification brings no picture or application icon |
| `parts`, `wrap` | icon, text, meter, buttons; `2` | As for [popups](Your-Own-Modules#tile). `meter` is the progress bar |
| `buttons-shown` | `on-click` | A click unfolds the buttons, with an "Open" button for the default action. `always` shows them, and a click then runs the default action |
| `buttons-position` | `below` | `beside` puts the buttons next to the text |
| `open-title` | `Open` | The label of that "Open" button |
| `rules` | `[]` | Changes for some notifications |

## Rules

A rule applies when everything in its `match` is equal: `app`, `desktop-entry`, `category`, or
`state` for the urgency (`low`, `normal`, `critical`). It may set any key above, `"popup": false`
to only keep it in the history, or `"ignore": true` to drop it:

```json
"notification": {
  "rules": [
    { "match": { "app": "niri" }, "ignore": true },
    { "match": { "app": "Screenshot" }, "duration-ms": 3000 }
  ]
}
```

To style one application's notifications, use its class, such as `.popup.app-firefox`.
