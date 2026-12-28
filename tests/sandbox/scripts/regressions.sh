# Bugs that only showed in the running program. Each check names what once went wrong.
# Clicks count on the default SCALE of 1.25.
fail(){ echo "FAIL: $1"; exit 1; }

start_island

# Leaving a page with Back left its password question open.
island open wifi-list
sleep 1.5
move 640 392; click; sleep 1.5
grep -q "call Connect Neighbour" "$WORK/iwd.log" || fail "no password was asked for"
move 460 40; click; sleep 1.5
grep -q "agent gave up on Neighbour" "$WORK/iwd.log" || fail "Back kept the question open"
island toggle; sleep 1

# A notification replacing a transient one was closed by the first one's timer.
id=$(notify-send -p -e -t 1500 "first")
sleep 0.5
notify-send -e -t 20000 -r "$id" "second"
sleep 2
island history --json | grep -q '"second"' || fail "the replacement closed early"
island dismiss --all

# A sender's terminal escapes came out of "island history".
notify-send "$(printf 'red \033[31m alert')" "$(printf 'body \033]0;title\007')"
sleep 0.5
island history | grep -q "$(printf '\033')" && fail "history passes escapes on"
island dismiss --all
sleep 6

# The pointer's leaving, noticed just before a reopening, closed the island that had just opened.
island toggle; sleep 1
move 640 150; sleep 0.5
island toggle; sleep 0.3
# A short page, which doesn't reach the pointer: coming back under it would hide the fault.
island dismiss --all
island open notification-list; sleep 1.5
covered 512 50 || fail "the reopened island closed by itself"
island toggle; sleep 1

# A popup that stays until dealt with was lost by opening and closing the island.
notify-send -u critical "Still here" "after the island was open"
sleep 1.5
island toggle; sleep 1.5; island toggle; sleep 1.5
shot critical-came-back
island dismiss --all
sleep 1
check_log

# A date longer than its tile wraps inside it, and GTK has nothing to complain about.
write_config '{"modules": {"date": {"format": "%A %e %B %Y, and then some more words"}},
"expanded": ["clock", "date"], "idle": ["clock", "date"]}'
sleep 2; island toggle; sleep 1.5; shot long-date; island toggle; sleep 1
check_log

# A config.json that could not be read at startup also lost the built-in modules.
island quit; sleep 1
echo '{ broken' > "$WORK/config/config.json"
ISLAND_CONFIG_DIR=$WORK/config run broken "$ISLAND"
sleep 3
island toggle; sleep 1.5
shot broken-config
grep -q "CRITICAL" "$WORK/broken.log" && fail "a broken config causes criticals"
island quit
echo "PASS: now look at critical-came-back.png and broken-config.png in $WORK"
