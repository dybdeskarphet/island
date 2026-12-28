# The pictures of the README, in assets/preview/: what each state looks like in the colours of the
# examples, and the open island in other colours too. Only made-up names and songs show.
#   SCALE=2 tests/sandbox/run.sh preview
OUT=$ROOT/assets/preview
mkdir -p "$OUT"
# The README is in English, whatever this machine speaks.
export LC_ALL=en_US.UTF-8
swaymsg -s "$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*.sock)" output HEADLESS-1 resolution 2560x2200 \
    > /dev/null

# The desktop behind the island, in one colour so that it can be cut away.
backdrop(){
    behind=$1
    { cat "$HERE/niri.kdl"; echo "output \"winit\" { scale ${SCALE:-1.25}; }"
        echo "layout { background-color \"$1\"; }"; } > "$WORK/niri.kdl"
    sleep 1
}
# What is on the screen, cut down to the island with a margin.
picture(){
    grim "$WORK/full.png"
    magick "$WORK/full.png" -trim +repage -bordercolor "$behind" -border 28 -strip "$OUT/$1.png"
}

for fake in tray screen-watcher; do
    [ -f "$HERE/fakes/$fake.vala" ] || continue
    valac --pkg gio-2.0 -o "$WORK/fake-$fake" "$HERE/fakes/$fake.vala" 2> "$WORK/valac.log" \
        || { cat "$WORK/valac.log"; exit 1; }
done
today=$(date +%F)
printf '{"items": [{"date": "%s", "title": "Stand-up", "subtitle": "10:00"}, ' "$today" \
    > "$WORK/events.json"
printf '{"date": "%s", "title": "Dinner with friends", "subtitle": "19:30"}]}\n' "$today" \
    >> "$WORK/events.json"
echo 20 > "$WORK/load"; echo 20 > "$WORK/heat"; echo 20 > "$WORK/disk-full"
limit(){ echo "\"$1\": {\"exec\": \"cat $WORK/$1\", \"interval\": 1, \"alert\": $2}"; }
settings="{\"popup-ms\": 4000, \"show-when-empty\": true, \
\"expanded\": [\"clock\", \"date\", \"media\", \"volume\", \"brightness\", \"microphone\", \
\"output\", \"dnd\", \"notifications\", \"cpu\", \"memory\", \"temperature\", \"disk\", \
\"battery\", \"wifi\", \"bluetooth\", \"tray\"], \
\"modules\": {\"bluetooth\": {\"size\": [2, 1]}, \
\"calendar\": {\"exec\": \"cat $WORK/events.json\"}, \
$(limit load '{"above": 80, "level": "warning", "title": "Memory is at {}%", "icon": "󰍛", "duration-ms": 2500}'), \
$(limit heat '{"above": 80, "title": "CPU at {}°C", "icon": "󰔏", "duration-ms": 2500}'), \
$(limit disk-full '{"above": 90, "class": "loud", "title": "Disk is {}% full", "icon": "󰋊", "duration-ms": 2500}')}}"

# The colours of the examples are what run.sh copies next to the config.
cp "$WORK/config/style.css" "$WORK/warm.css"
backdrop "#3b4252"
start_player
start_island "$settings"
sleep 4
picture closed

wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.65; sleep 0.8; picture popup-volume; sleep 4.5
wpctl set-mute @DEFAULT_AUDIO_SINK@ 1; sleep 0.8; picture popup-muted; sleep 4.5
wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; sleep 5
island set brightness 70; sleep 0.8; picture popup-brightness; sleep 4.5
notify-send -a Mail -A default=Open -A reply=Reply "Ada Lovelace" \
    "The numbers are in. Shall we go over them tomorrow?" > /dev/null 2>&1 &
sleep 1.2; picture popup-notification; island dismiss --all; sleep 1
notify-send -t 3000 -h int:value:60 "Copying files" "3 of 5"; sleep 1.2; picture popup-progress
island dismiss --all; sleep 1
notify-send -u critical "Battery very low" "Plug in now, or save your work."
sleep 1.2; picture popup-critical-notification; island dismiss --all; sleep 1

echo 85 > "$WORK/load"; sleep 1.8; picture alert-warning; sleep 3
echo 93 > "$WORK/heat"; sleep 1.8; picture alert-critical; sleep 3
echo 96 > "$WORK/disk-full"; sleep 1.8; picture alert-loud; sleep 4
picture closed-alerts
echo 20 > "$WORK/load"; echo 20 > "$WORK/heat"; echo 20 > "$WORK/disk-full"; sleep 3

"$WORK/fake-tray" > "$WORK/tray.log" 2>&1 & started+=($!)
notify-send -t 1000 "Kept for later" "An unread one"; sleep 3
picture closed-unread
island dnd on; sleep 2; picture closed-dnd; island dnd off; sleep 1

# Something in the history, for the open island and its list.
notify-send -a Mail -t 800 "Ada Lovelace" "The numbers are in."
notify-send -a Calendar -t 800 "Stand-up in 10 minutes" "Room 3"
sleep 3
island toggle; sleep 2.5; picture open-warm; island toggle; sleep 1
for page in wifi-list bluetooth-list notification-list calendar outputs battery-list; do
    island open "$page"; sleep 2.5; picture "page-${page%-list}"; island toggle; sleep 1
done

# The same island in other colours: only style.css differs.
: > "$WORK/config/style.css"
backdrop "#585b70"
sleep 1
island toggle; sleep 2.5; picture open-default; island toggle; sleep 1
cp "$HERE/light.css" "$WORK/config/style.css"
backdrop "#8fa1b3"
sleep 1
island toggle; sleep 2.5; picture open-light; island toggle; sleep 1
check_log
echo PASS
