# What keybinds would run: moving values and running actions from the command line.
start_island
top="212,0 600x200"
island set volume 40; sleep 2; shot at-40 "$top"; sleep 3
island set volume +10; sleep 1; shot at-50 "$top"; sleep 3
island set volume 100; sleep 3; island set volume +5; sleep 1; shot limit "$top"; sleep 3
island run volume toggle; sleep 1; shot muted "$top"; sleep 3
island set brightness -10; sleep 1; shot dimmer "$top"
{
    island set clock +5; echo "exit $?"
    island set nothing 5; echo "exit $?"
    island set volume louder; echo "exit $?"
} > "$WORK/errors.txt" 2>&1
check_log
