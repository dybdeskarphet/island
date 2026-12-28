# Another bar holds the tray first, as waybar does, and then goes away.
valac --pkg gio-2.0 -o "$WORK/fake-tray" "$HERE/fakes/tray.vala" 2> "$WORK/valac.log" \
    || { cat "$WORK/valac.log"; exit 1; }
valac --pkg gio-2.0 -o "$WORK/fake-watcher" "$HERE/fakes/watcher.vala" \
    "$ROOT/src/tray/watcher.vala" 2> "$WORK/valac.log" || { cat "$WORK/valac.log"; exit 1; }
run watcher "$WORK/fake-watcher"
other=${started[-1]}
sleep 1
run tray stdbuf -oL "$WORK/fake-tray"
sleep 1
start_island
shot behind "212,0 600x100"
kill "$other"; sleep 3; shot alone "212,0 600x100"
check_log
