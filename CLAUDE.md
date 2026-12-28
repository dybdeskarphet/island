# Island

A Dynamic Island style bar for niri on NixOS. Coding style is in @STYLE.md.

## Stack

Vala, GTK4, gtk4-layer-shell, niri IPC (workspaces and window titles), Astal libraries from
phase 3 (from the upstream flake), JSON config with json-glib, Meson, Nix flake with a Home
Manager module. One C file (`src/background-effect.c`) asks the compositor for blur.
UPower, BlueZ and iwd (the user runs iwd, not NetworkManager) are spoken to over D-Bus
directly, without a library.

Not used: AGS, Quickshell, libadwaita, any scripting runtime. Ask before adding a dependency.

## Design

- Floating pill, top centre. Three states: idle, activity, expanded.
- Only the idle pill's height is reserved; other states overlap windows.
- `config.json` holds content and behaviour, `style.css` holds looks.
- Walker stays the launcher.
- The idle pill shows workspace dots and the clock, plus warning icons only when something
  needs attention.
- Click expands. It closes when focus goes elsewhere, when the pointer leaves it (empty desktop
  takes no focus) or with Escape.
- The open island is a grid of square cells. Modules are built from blocks: size, icon, title,
  subtitle, states, pages (`opens`), lists. Extend the blocks rather than adding fixed widgets.
- Sliders are a thick pill with no handle.
- Ready-made modules are written in `data/presets.json` with the same blocks users have, not as
  widgets in Vala. Live data comes from `source` providers in `src/providers/`.
- The grid shows what the user wrote: tiles keep their size and order, and nothing moves or
  stretches to fill a gap. Aligning them is the user's job.
- The island's volume and brightness popups replace Avizo's. The user's niri keys run Avizo's
  `volumectl` and `lightctl`, so removing Avizo also means changing those binds.
- Brightness is for the laptop screen only.
- Media in the closed pill is only a short popup when the track changes.
- Notification history is a tile that opens a list. Only critical ones pop up during do not
  disturb. The closed pill shows a bell for unread and a crossed bell for do not disturb.
- Notifications behave like mako: kept in memory only, read with `island history`. The daemon is
  our own (`src/notifications/`), because Astal's always writes them to disk.
- Anything a keybind would do is a command of `island` (`src/cli.vala`).
- A click on a notification unfolds its buttons (Open for the default action); with none it
  dismisses.
- Album art and pictures are rounded everywhere.
- The island is 94% solid, blurred by the compositor behind. No borders or faint lines anywhere
  (the user finds them too bright). Corners are rounded, but not into capsules.
- Words, icons and buttons of list rows belong in the config (`row`, `sections` in
  `data/presets.json`). Sources report codes. Everything on the island must stay a module the
  user can add, remove or change.
- "Failures" means the user's own limits: any module's `alert` takes `above`, `below` or `is`,
  with their words. Don't add a fixed monitor for each thing they might care about.
- The tray speaks StatusNotifierItem and dbusmenu directly (`src/tray/`), and waits its turn
  for the watcher name while another bar holds it.
- Every stats tile opens a page with more. The user finds bare numbers dull.
- Tiles, popups, alerts, list rows and notifications are one card (`src/view/`). Don't give any of
  them a layout or field of its own.
- Commands behind clicks are the user's to choose; examples shouldn't assume any.
- The example config the user tries always has `auto-hide` on; that is how they use it.
- Show things off with the colours from the user's waybar `style.css` (`examples/colors.css`).
- Shown on all monitors by default, with popups on the focused one. Which monitors must be
  configurable.
- The window title is in the expanded view; `idle` in the config can add it to the pill.
- With `auto-hide`, the island is hidden and a 2 px strip at the top centre of the screen
  brings it back on hover. It then overlaps windows and reserves no space.
  `show-when-empty` keeps it out on a screen that has no window.
- Styling should be as open as waybar's: CSS classes for every module and state.

## Build

`meson.build` finds the sources and tests by itself, and `programs.island.settings` is freeform:
keep it that way. `flake.nix` should only change with a dependency.

## Releases

Versions are SemVer, kept in `VERSION` alone. To release: change it, add a section to
`CHANGELOG.md`, and push a `v<version>` tag, which makes the workflow build the Arch, Debian and
Fedora packages with `packaging/build.sh` and publish them. Only when the user asks.

## Docs

The docs are `docs/`, published as the GitHub wiki by `.github/workflows/wiki.yml`. Keep them in
step with the code. `README.md` stays minimal.

## Agreed contents

- Controls: volume and output switching, brightness, Wi-Fi/Ethernet, Bluetooth, DND, mic, media,
  calendar.
- Information: CPU, GPU, RAM, temperature, battery, disk, tray.
- Alerts: heat and load, power, privacy (screen share, mic), network and devices, failures.
  Shown as a popup that shrinks to an icon while the condition lasts.
- Whether an alert may bring out a hidden island is set per alert. By default only serious ones
  and volume or brightness do.
- The island is also the notification daemon.
- Users can define their own modules in the config: simpler than AGS, less limited than waybar.
  The user's niri, tablet and reload menus must not be hardcoded.

## Roadmap

1. Prototype: flake, pill, clock, spring animation. Done.
2. Basics: config and CSS reload, workspaces, window title, auto-hide, Home Manager module. Done.
3. Groundwork: tile grid, building blocks for user modules, pages, alert popups. Done.
4. Everyday: volume, brightness, mic, media. Done.
5. Notifications and do not disturb. Replaces mako. Done.
6. The rest: network, Bluetooth, battery, system stats, tray, calendar, their alerts,
   keybind actions. Replaces waybar. Done.
7. Debugging and optimization. Built; the user has yet to confirm it.

Finish and confirm a phase before starting the next.

## Rules for Claude

### Scope
- Do only what the current phase or the request asks. Suggest extras, don't build them.
- Edit files only in this directory. `~/code/nix` is read-only unless the user asks for a change there.
- Commit each working step, following STYLE.md. Never push or publish unless asked.
- Don't stop or replace waybar, mako or any service without asking.
- Don't add the island to `~/code/nix` until the user asks. They expect many iterations first.
- Ask when intent is unclear.
- Whenever the user's opinion is needed, without exception, send
  `notify-send -u critical` first. Normal notifications vanish after 5 s and they work elsewhere.
- Run test instances only on the `Virtual-1` output (`"monitors": ["Virtual-1"]` in every test
  config, written before launch). Islands on the other screens make the user's windows jump.

### Accuracy
- Check Astal and GTK APIs against the `.vapi`/`.gir` files or docs of the pinned version. Don't write them from memory.
- Before saying something works: `meson compile`, `meson test` if tests exist, `vala-lint`, and run it.
- Report what was not tested. Visual behaviour counts as untested until seen in a screenshot or confirmed by the user.
- Give measured numbers for performance claims, with how they were measured.

### Traps found so far
- A window that draws nothing is never mapped by GTK, so it gets no pointer events.
- A lambda that captures a local or a parameter keeps its object alive. Connect long-lived
  objects with methods and fields, disconnect them in an explicit teardown, and stress test
  reloads after touching this.
- niri gives a newly mapped on-demand surface keyboard focus.
- The user has `focus-follows-mouse`, so moving the pointer away takes focus.
- `Gtk.Application` and `Gtk.IconTheme.has_icon` on the user's theme index every icon in it, which
  is over 10 MB with Papirus. Keep the plain `GLib.Application`, the small symbol theme and
  `IconFiles` for application icons.
- glibc stops returning large freed blocks after the first one, unless the thresholds are fixed
  (`mallopt` in `main.vala`). Without that, a few screenshots held over 100 MB.
- CSS `backdrop-filter` makes GTK blur in software too, four times the animation CPU. The blur is
  requested directly instead, with GTK's own use of the protocol switched off.
- PSS depends on what else maps the same libraries. Compare builds in one run, or use RSS.
- A D-Bus object registered by a source outlives a config reload unless `stop ()` removes it.
- `wtype` must talk to the nested niri. Through the outer sway its keys arrive wrong: Return
  came through as Escape.
- The sandbox hides the user's theme, icons and pictures. Measure memory with their settings.
- A source that lists things may have no rows for a moment. A page sized to its content then
  collapses and grows again, animating for as long as that repeats.
- Rounded corners and lines drawn round boxes are costly to animate (cairo): measured with
  `tests/sandbox` scripts. `perf` isn't allowed here; callgrind works.
- A library may poll behind its back: Astal's mpris asked each player for its position every
  second (removed in `flake.nix`). Measure with `tests/sandbox` `polling` after adding one.
- CSS class names are shared with GTK's theme and the island's own window states. `.empty` moved
  the whole island, and `.heading` made tiles bold. Search before naming a class.

### Testing notifications
Run on a private bus (`dbus-run-session`), or the test takes over the user's notifications.

### Testing interactions
Clicks, keys and focus can be tested without touching the user's session, in `tests/sandbox/` (see
its README): headless sway, a nested niri with `focus-follows-mouse`, a virtual pointer, fake
services. Do this before handing over anything clickable. Screenshots alone missed a close bug.
Add a check to `scripts/regressions.sh` for a bug that only showed there, and see it fail first.

### Performance
- No polling when a signal or event stream exists.
- No running timers or tick callbacks while nothing on screen changes. The clock wakes once a minute.
- No subprocesses for data a library or socket provides.
- Never block the main loop.
- Read CPU, RAM and GPU stats only while they are visible.

### Communication
- Keep answers short. Explain Vala or GTK ideas when they come up, since the user is new to Vala.
- After a change, say which files changed and how to try it.
