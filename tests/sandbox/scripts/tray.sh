# Tray icons in the closed pill and the open island, their menus and clicks.
valac --pkg gio-2.0 -o "$WORK/fake-tray" "$HERE/fakes/tray.vala" 2> "$WORK/valac.log" \
    || { cat "$WORK/valac.log"; exit 1; }
start_island
run tray stdbuf -oL "$WORK/fake-tray"
sleep 2
all="0,0 1024x720"
shot pill "212,0 600x100"
# The second icon takes clicks, the first has a menu.
move 702 26; click; sleep 1; click right; sleep 1
move 669 26; click right; sleep 2; shot menu "$all"
# Into the submenu and out again, then pick the first entry, which closes the island.
move 640 226; click; sleep 1.5; shot sub "$all"
# The row that goes back, then the first entry.
move 640 99; click; sleep 1.5; shot back "$all"
move 640 99; click; sleep 2; shot picked "$all"
check_log
