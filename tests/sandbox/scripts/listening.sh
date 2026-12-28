# A command that stays running: every line updates the module, one that ends is started again
# after its interval, and none outlives the island.
printf 'one\n' > "$WORK/feed"
running(){
    local n=0 f
    for f in /proc/[0-9]*/cmdline; do
        [[ "$(tr '\0' ' ' < "$f" 2>/dev/null)" != "tail -n1 -F $WORK/feed " ]] || n=$((n + 1))
    done
    echo $n
}
newest(){
    local f
    for f in /proc/[0-9]*; do
        [[ "$(tr '\0' ' ' < "$f/cmdline" 2>/dev/null)" != "tail -n1 -F $WORK/feed " ]] \
            || echo "${f#/proc/}"
    done
}
# One that says nothing, and so would never notice by itself that nobody reads it.
sleeper="sleep 987.$$"
asleep(){
    local f
    for f in /proc/[0-9]*; do
        [[ "$(tr '\0' ' ' < "$f/cmdline" 2>/dev/null)" != "$sleeper " ]] || echo "${f#/proc/}"
    done
}
start_island "{\"idle\": [\"clock\", \"feed\", \"quiet-one\"], \
\"modules\": {\"feed\": {\"exec\": \"tail -n1 -F $WORK/feed\", \"interval\": 2}, \
\"quiet-one\": {\"exec\": \"$sleeper\"}}}"
top="212,0 600x100"
shot first "$top"
echo two >> "$WORK/feed"; sleep 1; shot second "$top"
[ "$(running)" = 1 ] || { echo "FAIL: $(running) commands, not one"; exit 1; }
before=$(newest)
kill "$before"; sleep 4
[ "$(running)" = 1 ] && [ "$(newest)" != "$before" ] || { echo "FAIL: not started again"; exit 1; }
# As closing its terminal would.
kill -HUP "$island_pid"; sleep 2
left=$(asleep)
[ -z "$left" ] || { kill $left; echo "FAIL: a command outlived the island"; exit 1; }
echo PASS
