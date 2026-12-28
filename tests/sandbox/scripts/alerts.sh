# A limit of the user's own on a command: the popup on a hidden island, while it holds and after.
printf 20 > "$WORK/reading"
start_island "{\"auto-hide\": true, \"show-when-empty\": false, \"modules\": {\"load\": \
{\"exec\": \"cat $WORK/reading\", \"interval\": 1, \"icon\": \"dialog-warning-symbolic\", \
\"alert\": {\"above\": 80, \"title\": \"Load is at {value}%\", \"subtitle\": \"your own words\", \
\"class\": \"loud\", \"duration-ms\": 0}}}}"
top="212,0 600x200"
shot quiet "$top"
printf 85 > "$WORK/reading"; sleep 3; shot raised "$top"
printf 93 > "$WORK/reading"; sleep 3; shot updated "$top"
sleep 4; shot stayed "$top"
printf 40 > "$WORK/reading"; sleep 4; shot ended "$top"
printf 85 > "$WORK/reading"; sleep 3
# Opening it is seeing it: the popup doesn't come back, the icon stays.
island toggle; sleep 1.5; shot open "212,0 600x400"; island toggle; sleep 4; shot seen "$top"
check_log
