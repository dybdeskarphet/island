# A picture of each state the island can be in, for looking over changes to the style.
echo '{"text": "92°C", "class": "critical", "alert": true}' > "$WORK/heat"
start_island "{\"modules\": {\"heat\": {\"alert\": true, \"exec\": \"cat $WORK/heat\"}}}"
top="180,0 660x200"
all="150,0 720x660"
shot alert-popup "$top"
sleep 5
shot closed-with-alert "$top"
wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.35; sleep 0.7; shot popup-volume "$top"; sleep 2
wpctl set-mute @DEFAULT_AUDIO_SINK@ 1; sleep 0.7; shot popup-muted "$top"; sleep 2
notify-send -a Mail -A default=Open -A reply=Reply -A later=Later \
    "A rather long subject line that will not fit on one line of the popup" \
    "The body of the message, with <b>bold</b> and <i>italic</i> words, long enough to need the \
second line and then some more so that it has to be cut off somewhere." >/dev/null 2>&1 &
sleep 1; shot popup-notification "$top"
notify-send -h int:value:60 "Copying files" "3 of 5"; sleep 1; shot popup-progress "$top"; sleep 1
island toggle; sleep 2; shot open "$all"; island toggle
island open notification-list; sleep 1.5; shot list-notifications "$all"
# The second row: the one with actions.
move 640 225; click; sleep 1; shot list-unfolded "$all"; island toggle
island dismiss --all; sleep 0.5
island open notification-list; sleep 1.5; shot list-empty "$all"; island toggle
island dnd on; sleep 1.5; shot closed-dnd "$top"; island dnd off
island open wifi-list; sleep 1.5; move 640 442; click; sleep 1; text "secret"; shot wifi-password "$all"
key Return; sleep 1.5; shot wifi-rejected "$all"; island toggle
island open bluetooth-list; sleep 1.5; move 780 98; click; sleep 1; shot bluetooth-scanning "$all"
# The last of "My devices", to see it move up to "Connected".
move 640 344; click; sleep 1.5; shot bluetooth-connected "$all"
island toggle
echo "done"
