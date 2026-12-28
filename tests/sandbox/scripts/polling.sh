# What the island does while nothing happens: processor time, wakeups, files read under /proc and
# /sys, and how often a playing music player is asked where it is.
seconds=30
ticks=$(getconf CLK_TCK)
processor(){ awk -v tick="$ticks" '{printf "%d", ($14 + $15) * 1000 / tick}' "/proc/$island_pid/stat"; }
# Thread by thread, because one that ends takes its count with it.
wakeups(){ grep '^voluntary' "/proc/$island_pid"/task/*/status; }
woken(){ awk 'NR==FNR {before[$1] = $2; next} {n += $2 - before[$1]} END {print n + 0}' \
    <(echo "$1") <(echo "$2"); }
asked(){ grep -c "position asked" "$WORK/player.log" || true; }
measure(){
    local t w a
    t=$(processor) w="$(wakeups)" a=$(asked)
    sleep $seconds
    echo "$1: $(($(processor) - t)) ms, $(woken "$w" "$(wakeups)") wakeups, \
$(($(asked) - a)) position requests in $seconds s"
}
start_player
start_island
sleep 3
measure "closed, music playing"
island toggle; sleep 2
measure "open, music playing"
island toggle
check_log
