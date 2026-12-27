# Island

A Dynamic Island style bar for niri on NixOS. Coding style is in @STYLE.md.

## Stack

Vala, GTK4, gtk4-layer-shell, Astal libraries (from the upstream flake), niri IPC,
JSON config with json-glib, Meson, Nix flake with a Home Manager module.

Not used: AGS, Quickshell, libadwaita, any scripting runtime. Ask before adding a dependency.

## Design

- Floating pill, top centre. Three states: idle, activity, expanded.
- Only the idle pill's height is reserved; other states overlap windows.
- `config.json` holds content and behaviour, `style.css` holds looks.
- Walker stays the launcher.
- The idle pill shows workspace dots and the clock, plus warning icons only when something
  needs attention.
- Click expands. Escape or clicking elsewhere closes.
- Shown on all monitors by default, with popups on the focused one. Which monitors must be
  configurable.

## Roadmap

1. Prototype: flake, pill, clock, spring expand and collapse. Measure RAM and idle CPU.
2. Basics: config and CSS reload, workspaces, window title, Home Manager module.
3. Activity: volume, brightness, media.
4. System: battery, network, Bluetooth, mic, audio output, tray, stats. Replaces waybar.
5. Notifications: popups, actions, do not disturb. Replaces mako.
6. Polish: keybind actions, immersive mode, multiple monitors.

Phase 1 decides whether the stack stays. Finish and confirm a phase before starting the next.

## Rules for Claude

### Scope
- Do only what the current phase or the request asks. Suggest extras, don't build them.
- Edit files only in this directory. `~/code/nix` is read-only unless the user asks for a change there.
- Commit each working step, following STYLE.md. Never push or publish unless asked.
- Don't stop or replace waybar, mako or any service without asking.
- Ask when intent is unclear.

### Accuracy
- Check Astal and GTK APIs against the `.vapi`/`.gir` files or docs of the pinned version. Don't write them from memory.
- Before saying something works: `meson compile`, `meson test` if tests exist, `vala-lint`, and run it.
- Report what was not tested. Visual behaviour counts as untested until seen in a screenshot or confirmed by the user.
- Give measured numbers for performance claims, with how they were measured.

### Performance
- No polling when a signal or event stream exists.
- No running timers or tick callbacks while nothing on screen changes. The clock wakes once a minute.
- No subprocesses for data a library or socket provides.
- Never block the main loop.
- Read CPU, RAM and GPU stats only while they are visible.

### Communication
- Keep answers short. Explain Vala or GTK ideas when they come up, since the user is new to Vala.
- After a change, say which files changed and how to try it.
