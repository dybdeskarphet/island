# Turning notifications off in the config hands the service back, and on again takes it.
owned(){ dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus \
    org.freedesktop.DBus.NameHasOwner string:org.freedesktop.Notifications | grep -o 'true\|false'; }
start_island
[ "$(owned)" = true ] || { echo "FAIL: not the notification daemon"; exit 1; }
write_config '{"modules": {"notification": {"enabled": false}}}'; sleep 2
[ "$(owned)" = false ] || { echo "FAIL: still the notification daemon"; exit 1; }
write_config; sleep 2
[ "$(owned)" = true ] || { echo "FAIL: did not take it back"; exit 1; }
notify-send "Back" "and listening"; sleep 1
island history | grep -q Back || { echo "FAIL: the notification was lost"; exit 1; }
check_log
echo PASS
