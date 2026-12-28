# niri drops a reader that falls behind. The island has to find the stream again, which shows in
# niri being able to drop it a second time.
dropped(){ grep -c "reading events too slowly" "$WORK/niri.log" || true; }
fall_behind(){
    kill -STOP "$island_pid"
    for i in $(seq 1500); do niri msg action toggle-overview; done
    kill -CONT "$island_pid"
    sleep 3
}
start_island
fall_behind
[ "$(dropped)" = 1 ] || { echo "FAIL: niri did not drop it, so nothing was tested"; exit 1; }
fall_behind
[ "$(dropped)" = 2 ] || { echo "FAIL: the island never came back"; exit 1; }
grep -q "event stream is back" "$WORK/island.log" || { echo "FAIL: no word of its return"; exit 1; }
kill -0 "$island_pid" || { echo "FAIL: the island is gone"; exit 1; }
echo PASS
