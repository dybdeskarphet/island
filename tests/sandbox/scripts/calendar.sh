# Events from a command: marked days and the rows of the one picked.
cat > "$WORK/events.sh" <<'END'
today=$(date +%F)
other=$(date +%Y-%m-)03
cat <<JSON | tr -d '\n'
{"items": [
 {"date": "$today", "title": "Dentist", "subtitle": "14:00"},
 {"date": "$today", "title": "Call home", "subtitle": "19:30"},
 {"date": "$other", "title": "Rent is due"}
]}
JSON
END
start_island "{\"modules\": {\"calendar\": {\"exec\": \"sh $WORK/events.sh\"}}}"
area="0,0 1024x720"
island open calendar; sleep 2; shot today "$area"
move 641 162; click; sleep 1.5; shot third "$area"
move 697 162; click; sleep 1.5; shot fourth "$area"
check_log
