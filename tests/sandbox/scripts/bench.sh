# Processor time and memory of the usual things. Compare two builds with ISLAND=path, run one
# after the other: the numbers move with what else the machine is doing.
milliseconds(){ awk -v tick="$(getconf CLK_TCK)" '{printf "%d", ($14 + $15) * 1000 / tick}' \
    "/proc/$island_pid/stat"; }
# spent NAME TIMES COMMAND: processor time per run of the command.
spent(){
    local name=$1 times=$2 before after
    shift 2
    before=$(milliseconds)
    for i in $(seq "$times"); do "$@" "$i"; done
    sleep 1
    after=$(milliseconds)
    echo "$name: $(((after - before) / times)) ms each"
}
open_close(){ island toggle; sleep 0.6; island toggle; sleep 0.6; }
volume(){ wpctl set-volume @DEFAULT_AUDIO_SINK@ "0.$((30 + $1 % 40))"; sleep 0.15; }
notification(){ notify-send "Sender $1" "A message that is long enough to be cut off somewhere"; sleep 0.05; }

start_island
sleep 3
echo "at start: $(memory)"
before=$(milliseconds); sleep 30; after=$(milliseconds)
echo "idle: $((after - before)) ms in 30 s"
spent "open and close" 20 open_close
spent "volume change" 40 volume
spent "notification" 100 notification
spent "open and close, 50 notifications kept" 10 open_close
island dismiss --all
sleep 3
echo "at end: $(memory)"
check_log
