# How often an island with nothing to do wakes up, thread by thread. A module of yours that runs a
# command on a timer counts too: EXTRA can turn one off.
start_island
# CPU the island used, and the commands it ran and waited for, in milliseconds.
cpu(){ awk -v tick="$(getconf CLK_TCK)" '{sub(/.*\) /, "");
    printf "%d %d", ($12 + $13) * 1000 / tick, ($14 + $15) * 1000 / tick}' \
    "/proc/$island_pid/stat"; }
sleep 8
count(){
    for t in /proc/$island_pid/task/*; do
        echo "$(basename $t) $(tr ' ' '_' < $t/comm) \
$(awk '/^voluntary/{print $2}' $t/status)"
    done
}
count > "$WORK/before"
read -r own_before ran_before <<< "$(cpu)"
sleep 30
count > "$WORK/after"
read -r own_after ran_after <<< "$(cpu)"
echo "CPU in 30 s: $((own_after - own_before)) ms itself, $((ran_after - ran_before)) ms in commands"
awk 'NR==FNR{b[$1]=$3; next} {print $2, $1, $3 - b[$1], "wakeups in 30 s"}' \
    "$WORK/before" "$WORK/after"
echo "work: $WORK"
