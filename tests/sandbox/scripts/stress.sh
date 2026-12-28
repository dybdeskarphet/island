# What comes and goes while the island runs, many times over, to catch leaks: tray icons and
# their menus, calendar events, alerts, the microphone and reloads.
valac --pkg gio-2.0 -o "$WORK/fake-tray" "$HERE/fakes/tray.vala" 2> "$WORK/valac.log" \
    || { cat "$WORK/valac.log"; exit 1; }
printf '{"items": [{"date": "%s", "title": "Something"}]}\n' "$(date +%F)" > "$WORK/events.json"
printf 20 > "$WORK/reading"
pw-loopback --capture-props='node.name=fake-mic-in' \
    --playback-props='media.class=Audio/Source node.name=fake-mic' > "$WORK/loopback.log" 2>&1 &
loopback=$!
settings="{\"modules\": {\"calendar\": {\"exec\": \"cat $WORK/events.json\"}, \
\"load\": {\"exec\": \"cat $WORK/reading\", \"interval\": 1, \"icon\": \"!\", \
\"alert\": {\"above\": 80, \"title\": \"Load {}\", \"duration-ms\": 500}}}}"
start_island "$settings"
round(){
    "$WORK/fake-tray" > "$WORK/tray.log" 2>&1 &
    tray=$!
    sleep 0.6
    move 669 26; click right; sleep 0.5
    island toggle; sleep 0.3
    kill $tray; wait $tray 2>/dev/null
    island open calendar; sleep 0.5; island toggle; sleep 0.3
    printf 90 > "$WORK/reading"; pw-record --target fake-mic "$WORK/heard.wav" \
        > /dev/null 2>&1 &
    recorder=$!
    sleep 1.3
    printf 20 > "$WORK/reading"; kill $recorder; wait $recorder 2>/dev/null
    [ $(($1 % 5)) -ne 0 ] || { write_config "$settings"; sleep 0.6; }
    sleep 0.5
}
state(){ echo "after $1 rounds: $(memory), $(ls "/proc/$island_pid/fd" | wc -l) files open"; }
done_=0
for upto in ${ROUNDS:-5 20 40}; do
    while [ $done_ -lt $upto ]; do done_=$((done_ + 1)); round $done_; done
    state $upto
done
# A menu still opens after all of that.
"$WORK/fake-tray" > "$WORK/tray.log" 2>&1 &
tray=$!
sleep 1; move 669 26; click right; sleep 1; shot menu "0,0 1024x500"
kill $tray $loopback
check_log
echo PASS
