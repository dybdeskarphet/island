# Island

A Dynamic Island style bar for niri. Coding style is in @STYLE.md.

## Stack

Vala, GTK4, gtk4-layer-shell, niri IPC (workspaces and window titles), Astal libraries for audio
and media (from the upstream flake), JSON config with json-glib, Meson, and a Nix flake with a
Home Manager module. One C file (`src/background-effect.c`) asks the compositor for blur. UPower,
BlueZ and iwd (not NetworkManager) are spoken to over D-Bus directly, without a library.

Deliberately not used: AGS, Quickshell, libadwaita, any scripting runtime. Ask before adding a
dependency.

## Design

The island

- A floating pill at the top centre with three states: idle, activity, expanded.
- Only the idle pill's height is reserved; the other states overlap windows.
- The closed pill stays quiet: workspaces, the clock, and icons only for what needs attention.
- A click expands it. It closes when focus goes elsewhere, when the pointer leaves it (an empty
  desktop takes no focus) or with Escape.
- Shows on all monitors by default, with popups on the focused one.
- Is also the notification daemon. It is not a launcher.

Everything is a module

- Whatever is on the island can be added, removed or changed in `config.json`; looks are in
  `style.css`, with CSS classes for every module and state.
- Ready-made modules are written in `data/presets.json` with the same blocks users have, not as
  widgets in Vala. Live data comes from `source` providers in `src/providers/`, which report
  codes; words and icons belong in the config.
- Modules are built from blocks: size, icon, title, subtitle, states, pages (`opens`), lists.
  Extend the blocks rather than adding fixed widgets.
- Tiles, popups, alerts, list rows and notifications are one card (`src/view/`). Don't give any of
  them a layout or field of its own.
- The open island is a grid of square cells that shows what the user wrote: tiles keep their size
  and order, and nothing moves or stretches to fill a gap.
- Anything a keybind would do is a command of `island` (`src/cli.vala`). Commands behind clicks
  are the user's to choose.

Behaviour

- Alerts are the user's own limits (`above`, `below`, `is`), with their words. Don't add a fixed
  monitor for each thing someone might care about.
- A tile that shows a measurement opens a page with more.
- Media in the closed pill is only a short popup when the track changes.
- Brightness is for the laptop screen only.
- Notifications behave like mako: kept in memory only. The daemon is the island's own
  (`src/notifications/`), because Astal's always writes them to disk.
- The tray speaks StatusNotifierItem and dbusmenu directly (`src/tray/`), and waits its turn for
  the watcher name while another bar holds it.
- The default look is nearly solid with blur behind, rounded but not into capsules, with no
  borders or faint lines.

## Build and test

```sh
nix build                                   # builds, and runs the tests and vala-lint
nix develop                                 # then meson setup, compile and test as usual
nix develop .#sandbox -c tests/sandbox/run.sh regressions   # after nix build
```

Nix only sees files git tracks, so `git add` a new file before building. `meson.build` finds the
sources and tests by itself, and `programs.island.settings` is freeform: keep it that way.
`flake.nix` should only change with a dependency.

## CI and releases

- `.github/workflows/ci.yml` builds every commit and pull request, and runs
  `.github/scripts/checks.sh` (nixfmt, actionlint, shellcheck, links in the docs).
- `package.yml` builds the Arch, Debian and Fedora packages with `packaging/build.sh` and starts
  each with `packaging/smoke.sh`, weekly and for releases.
- Versions are SemVer, kept in `VERSION` alone. To release: change it, add a section to
  `CHANGELOG.md`, and push a `v<version>` tag.

## Docs

The docs are `docs/`, published as the GitHub wiki by `wiki.yml`. Keep them in step with the code.
`README.md` stays minimal.

## Working here

- Do what was asked; suggest extras rather than building them. Ask when the intent is unclear.
- The to-do list is the repository's GitHub issues; there is no TODO file. A commit that finishes
  one says `fixes #<number>`.
- Commit each working step, following STYLE.md. Don't push, tag or publish unless asked.
- Don't stop or replace a running bar, notification daemon or other service without asking. Try
  things in the sandbox, not on the screen the developer is working at.
- Check Astal and GTK APIs against the `.vapi`/`.gir` files or docs of the pinned version. Don't
  write them from memory.
- Before saying something works: build, run the tests and vala-lint, and run it.
- Report what was not tested. Visual behaviour counts as untested until seen in a screenshot or
  confirmed by a person.
- Give measured numbers for performance claims, with how they were measured.

## Traps found so far

- `Gtk.Overlay` squeezes a child into its own size. The pill places its contents itself, or they
  change their layout on every frame of the animation: labels wrap and scrollers show a bar.
- A window that draws nothing is never mapped by GTK, so it gets no pointer events.
- A lambda that captures a local or a parameter keeps its object alive. Connect long-lived
  objects with methods and fields, disconnect them in an explicit teardown, and stress test
  reloads after touching this.
- niri gives a newly mapped on-demand surface keyboard focus.
- With niri's `focus-follows-mouse`, moving the pointer away takes focus.
- `Gtk.Application` and `Gtk.IconTheme.has_icon` on the user's theme index every icon in it,
  which is over 10 MB with Papirus. Keep the plain `GLib.Application`, the small symbol theme and
  `IconFiles` for application icons.
- glibc stops returning large freed blocks after the first one, unless the thresholds are fixed
  (`mallopt` in `main.vala`). Without that, a few screenshots held over 100 MB.
- CSS `backdrop-filter` makes GTK blur in software too, four times the animation CPU. The blur is
  requested directly instead, with GTK's own use of the protocol switched off.
- PSS depends on what else maps the same libraries. Compare builds in one run, or use RSS.
- A D-Bus object registered by a source outlives a config reload unless `stop ()` removes it.
- A source that lists things may have no rows for a moment. A page sized to its content then
  collapses and grows again, animating for as long as that repeats.
- Rounded corners and lines drawn round boxes are costly to animate (cairo): measured with
  `tests/sandbox` scripts. Where `perf` isn't allowed, callgrind works.
- A library may poll behind its back: Astal's mpris asked each player for its position every
  second (removed in `flake.nix` and `packaging/build.sh`). Measure with the sandbox's `polling`
  script after adding one.
- CSS class names are shared with GTK's theme and the island's own window states. `.empty` moved
  the whole island, and `.heading` made tiles bold. Search before naming a class.

## Testing

- Notifications: run on a private bus (`dbus-run-session`), or the test takes over the desktop's
  notifications.
- Clicks, keys and focus: `tests/sandbox/` (see its README) has a headless sway, a nested niri, a
  virtual pointer and fake services, so none of it touches your session. Do this before handing
  over anything clickable; screenshots alone missed a close bug. Add a check to
  `scripts/regressions.sh` for a bug that only showed there, and see it fail first.
- `wtype` must talk to the nested niri. Through the outer sway its keys arrive wrong: Return
  came through as Escape.

## Performance

- No polling when a signal or event stream exists.
- No running timers or tick callbacks while nothing on screen changes. The clock wakes once a
  minute.
- No subprocesses for data a library or socket provides.
- Never block the main loop.
- Read CPU, RAM and GPU stats only while they are visible or an alert needs them.
