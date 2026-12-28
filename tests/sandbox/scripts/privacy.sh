# The microphone alert, from a real recording stream on a virtual microphone.
pw-loopback --capture-props='node.name=fake-mic-in' \
    --playback-props='media.class=Audio/Source node.name=fake-mic node.description=FakeMic' \
    > "$WORK/loopback.log" 2>&1 &
loopback=$!
sleep 2
start_island '{"auto-hide": true, "show-when-empty": false}'
top="212,0 600x200"
shot silent "$top"
pw-record --target fake-mic "$WORK/heard.wav" > "$WORK/record.log" 2>&1 &
recorder=$!
sleep 3; shot listening "$top"
island open mic-use; sleep 2; shot tile "212,0 600x400"; island toggle
kill $recorder; sleep 2; island toggle; sleep 2; shot after "212,0 600x400"
kill $loopback

# The screen share alert, from a program that copies the screen as a recorder does.
pywayland-scanner -i "$WAYLAND_XML" \
    "$WLR_PROTOCOLS/unstable/wlr-screencopy-unstable-v1.xml" -o "$WORK/proto" >> "$WORK/scanner.log"
island toggle
python3 "$HERE/fakes/screen-watcher.py" "$WORK" > "$WORK/screen.log" 2>&1 &
screen=$!
for i in 1 2 3 4; do move $((200 + i * 50)) 500; sleep 0.5; done
niri msg casts > "$WORK/casts.txt" 2>&1
shot sharing "$top"
# niri ends a share of this kind some seconds after the last frame was asked for.
kill $screen; sleep 8; shot stopped "$top"
check_log
