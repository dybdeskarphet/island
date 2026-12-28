`~/.config/island/style.css` is laid over the
[default look](https://github.com/dybdeskarphet/island/blob/main/data/style.css), and reloads
when saved, as does any file it imports from the same folder.

## Colours

Redefine these names to change the whole island:

| Name | Default | Used for |
|---|---|---|
| `island_background` | `#101014` | The island itself |
| `island_foreground` | `#e6e6ea` | Text |
| `island_muted` | `#9a9aa5` | Subtitles |
| `island_accent` | `#8ab4f8` | Sliders and tiles that are on |
| `island_urgent` | `#f28b82` | Critical |
| `island_warning` | `#fdd663` | Warnings |
| `island_surface` | `#24242b` | Tiles |
| `island_surface_hover` | `#32323b` | Tiles under the pointer |

For example, a light island:

```css
@define-color island_background #f6f4ef;
@define-color island_foreground #1c1b1a;
@define-color island_muted #6b665f;
@define-color island_accent #3a6ea5;
@define-color island_urgent #c0392b;
@define-color island_warning #8a5d00;
@define-color island_surface #e4e0d8;
@define-color island_surface_hover #d5d0c6;
```

<img src="https://github.com/dybdeskarphet/island/raw/main/assets/preview/open-default.png" width="240" alt="The default colours"> <img src="https://github.com/dybdeskarphet/island/raw/main/assets/preview/open-light.png" width="240" alt="The light colours above">

[`examples/`](https://github.com/dybdeskarphet/island/tree/main/examples) has a style that takes
its colours from a waybar theme.

## Selectors

| Selector | What |
|---|---|
| `window.island.is-idle`, `.is-activity`, `.is-expanded`, `.is-hidden`, `.empty` | State of the island |
| `.pill`, `.idle`, `.activity`, `.expanded`, `.grid`, `.page`, `.back` | The shape and its views |
| `.tile`, `.tile.<name>`, `.tile.clickable`, `.tile.active`, `.banner` | Boxes of the grid |
| `.icon`, `.tile-title`, `.subtitle`, `.note`, `.title-row` | Parts of a card |
| `.symbol`, `.image`, `.buttons button` | Its circle or picture, and its buttons |
| `.pill-slider`, `.pill-slider .fill`, `.card-bar` | Sliders, and the bar in popups |
| `.module`, `.<name>`, `.<type>`, your `class` | Modules |
| `.warning`, `.critical`, a state's name, any `class` a command prints | State of a command |
| `.popup`, `.popup.<name>`, `.popup.loud`, `.toast` | Popups, and those inside the open island |
| `.popup.notification`, `.app-<name>`, `.low`, `.normal`, `.critical` | Notifications, by application and urgency |
| `.alerts`, `.alert-icon` | Alert icons in the closed pill |
| `.entry`, `.entry.active`, `.dismiss`, `.placeholder` | A list row, its ×, and an empty list's text |
| `.list-title`, `.list-header`, `.page-header` | Headings |
| `.dot`, `.dot.active`, `.dot.focused`, `.dot.urgent` | Workspaces |

## Blur

The island is slightly see-through, with what is behind it blurred. niri needs nothing set up for
that, but blurs only the wallpaper by default. To blur the windows under the island, at some GPU
cost, add to niri's config:

```kdl
layer-rule {
    match namespace="^island$"
    background-effect {
        xray false
    }
}
```

For a solid island, set `"blur": false` and give `.pill`, `.tile` and `.entry` solid backgrounds.

## Borders

The island has none of its own. `.pill, .tile { box-shadow: inset 0 0 0 1px gray; }` adds some.
