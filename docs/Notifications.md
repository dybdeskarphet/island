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
| `open-title` | `Open` | The button that opens a notification, where its buttons are folded |
| `icon` | a bell | Used when the notification brings no picture or app icon |
| `parts`, `wrap` | icon, text, meter, buttons; `2` | As for popups. `meter` is the progress bar, under the text |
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
