# The sandbox

Runs the island where nobody sees it, so clicks, keys, pages and reloads can be tested without
touching your session: a headless sway, a niri inside it, a virtual pointer, a private message bus
and sound server, and fake UPower, BlueZ and iwd.

```sh
nix build
nix develop .#sandbox -c tests/sandbox/run.sh tour     # a picture of every page
nix develop .#sandbox -c tests/sandbox/run.sh reload   # leaks across config reloads
nix develop .#sandbox -c tests/sandbox/run.sh regressions
nix develop .#sandbox -c tests/sandbox/run.sh looks    # every state, for checking the style
nix develop .#sandbox -c tests/sandbox/run.sh bench    # processor time and memory
nix develop .#sandbox -c tests/sandbox/run.sh stress   # tray, calendar, alerts and mic, over and over
nix develop .#sandbox -c tests/sandbox/run.sh idle-trace  # wakeups and CPU with nothing to do
nix develop .#sandbox -c tests/sandbox/run.sh niri-drop  # the event stream, dropped by niri
nix develop .#sandbox -c tests/sandbox/run.sh listening  # commands that stay running
```

Each run prints the folder in `/tmp` that holds its pictures and logs, and fails if the island
logged a warning.

A test is a shell script that `session.sh` sources. It can call `start_island ['JSON']`,
`island <command>`, `move X Y`, `click [right]`, `scroll N`, `key Name`, `text "words"`,
`shot name ["X,Y WxH"]`, `covered X Y`, `memory` and `check_log`. `SCALE` sets the screen scale (1.25, which the
clicking scripts count on) and `EXTRA`
lays JSON over the example config.

The island gets none of your theme, font settings or icons here, so measure memory against
another build run the same way, not against your own session.
