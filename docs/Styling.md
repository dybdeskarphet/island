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
The island has no borders of its own. `.pill, .tile { box-shadow: inset 0 0 0 1px gray; }` adds some.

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
| `.app-<name>` | A notification, by its application: `.app-firefox`, `.app-notify-send` |
| `.alerts`, `.alert-icon` | Alert icons in the closed pill |
| `.popup`, `.popup.<name>` | A popup |
| `.entry`, `.entry.active`, `.dismiss` | A list row and its × |
| `.list-title`, `.list-header`, `.page-header`, `.toast` | Headings, and popups inside the open island |
| `.popup.notification`, `.popup.<app-name>`, `.low`, `.normal`, `.critical` | Notifications |
| `.placeholder` | The text of an empty list |
| `.dot`, `.dot.active`, `.dot.focused`, `.dot.urgent` | Workspaces |

The default look and its colour names are in [`data/style.css`](https://github.com/dybdeskarphet/island/blob/main/data/style.css).
