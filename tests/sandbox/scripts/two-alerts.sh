# Two popups that stay up: the second covers the first, which comes back when the second ends.
printf 20 > "$WORK/first"; printf 20 > "$WORK/second"
module(){ echo "\"$1\": {\"exec\": \"cat $WORK/$1\", \"interval\": 1, \"icon\": \"!\", \
\"alert\": {\"above\": 80, \"title\": \"The $1 one is at {}\", \"duration-ms\": 0}}"; }
start_island "{\"auto-hide\": true, \"show-when-empty\": false, \"modules\": \
{$(module first), $(module second)}}"
top="212,0 600x120"
printf 85 > "$WORK/first"; sleep 3; shot first "$top"
printf 90 > "$WORK/second"; sleep 3; shot second "$top"
# The first changes while covered, and must come back saying what is true now.
printf 95 > "$WORK/first"; sleep 3
printf 20 > "$WORK/second"; sleep 3; shot back "$top"
printf 20 > "$WORK/first"; sleep 3; shot gone "$top"
check_log
echo PASS
