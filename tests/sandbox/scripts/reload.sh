# Reloads the settings many times, open and closed, to catch leaks and things left registered.
start_island
reload(){
    for i in $(seq "$1"); do
        [ $((i % 4)) -ne 0 ] || island toggle
        write_config
        sleep 0.4
    done
    sleep 2
}
reload 20
echo "after 20 reloads: $(memory), $(ls "/proc/$island_pid/fd" | wc -l) files open"
reload 100
echo "after 120 reloads: $(memory), $(ls "/proc/$island_pid/fd" | wc -l) files open"
check_log
echo PASS
