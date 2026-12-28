# Opens the island and every page, takes a picture of each and fails on any warning.
start_island
island toggle
sleep 2
shot grid
island toggle
for page in cpu-list memory-list gpu-list sensor-list disk-list battery-list wifi-list \
    bluetooth-list notification-list outputs calendar; do
    island open "$page"
    sleep 1.5
    shot "$page"
    island toggle
    sleep 0.5
done
check_log
echo "PASS: $(memory)"
