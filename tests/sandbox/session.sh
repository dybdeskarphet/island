# Sets up the screen, the sound server and the fake services, then sources the test script.
# Run by run.sh inside a private message bus.

# Nothing of the user's session or files may be reached from here.
unset WAYLAND_DISPLAY DISPLAY NIRI_SOCKET SWAYSOCK I3SOCK PIPEWIRE_REMOTE PULSE_SERVER
export HOME=$WORK/home XDG_RUNTIME_DIR=$WORK/runtime
export XDG_CONFIG_HOME=$HOME/config XDG_STATE_HOME=$HOME/state XDG_CACHE_HOME=$HOME/cache
export GSETTINGS_BACKEND=memory GDK_DEBUG=no-portals NO_AT_BRIDGE=1
export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS
mkdir -p "$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d" "$WORK/config" "$WORK/backlight"
mkdir -m 700 "$XDG_RUNTIME_DIR"
cp "$HERE/no-hardware.conf" "$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d/"
cp "$ROOT"/examples/*.css "$WORK/config/"
echo 255 > "$WORK/backlight/max_brightness"
echo 128 > "$WORK/backlight/brightness"
echo 52000 > "$WORK/temperature"

started=()
stop_all(){ kill "${started[@]}" 2>/dev/null; wait 2>/dev/null; }
trap stop_all EXIT
# Runs a program in the background, logging to a file, until the test ends.
run(){ local log=$1; shift; "$@" >"$WORK/$log.log" 2>&1 & started+=($!); }

run pipewire pipewire
sleep 1
run wireplumber wireplumber
sleep 1.5
node(){
    pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=$1 \
        node.description=\"$2\" media.class=$3 object.linger=true audio.position=[FL FR] }" \
        >/dev/null
}
node one "Dummy Speakers" Audio/Sink
node two "Dummy Headphones" Audio/Sink
node microphone "Dummy Microphone" Audio/Source

for fake in upower bluez iwd; do
    valac --pkg gio-2.0 -o "$WORK/fake-$fake" "$HERE/fakes/$fake.vala" 2>"$WORK/valac.log" \
        || { cat "$WORK/valac.log"; exit 1; }
    run "$fake" stdbuf -oL "$WORK/fake-$fake"
done

# A headless sway, with a niri window filling its screen.
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman run sway sway -c "$HERE/sway.conf"
for _ in $(seq 50); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.1; done
export WAYLAND_DISPLAY=wayland-1

pywayland-scanner -i "$WAYLAND_XML" \
    "$WLR_PROTOCOLS/unstable/wlr-virtual-pointer-unstable-v1.xml" -o "$WORK/proto" >"$WORK/scanner.log" 2>&1
mkfifo "$WORK/pointer"
python3 "$HERE/pointer.py" "$WORK" <"$WORK/pointer" >"$WORK/pointer.log" 2>&1 &
started+=($!)
exec 3>"$WORK/pointer"
# A keyboard that stays, so that there is one to give focus to.
run keyboard wtype -s 600000 -k Shift_L

cp "$HERE/niri.kdl" "$WORK/niri.kdl"
# A fraction, as on many laptops. Scripts that click count on this default.
echo "output \"winit\" { scale ${SCALE:-1.25}; }" >> "$WORK/niri.kdl"
LIBGL_ALWAYS_SOFTWARE=1 run niri niri -c "$WORK/niri.kdl"
for _ in $(seq 100); do ls "$XDG_RUNTIME_DIR"/niri.wayland-*.sock >/dev/null 2>&1 && break; sleep 0.1; done
export NIRI_SOCKET=$(ls "$XDG_RUNTIME_DIR"/niri.wayland-*.sock | head -1)
export WAYLAND_DISPLAY=$(basename "$NIRI_SOCKET" | cut -d. -f2)
sleep 1

# What test scripts can use.
write_config(){ python3 -I "$HERE/config.py" "$ROOT" "$WORK" "${EXTRA:-{\}}" "$@"; }
start_island(){
    write_config "$@"
    ISLAND_CONFIG_DIR=$WORK/config run island "$ISLAND"
    island_pid=${started[-1]}
    sleep 3
}
island(){ "$ISLAND" "$@"; }
# Coordinates are sway's pixels: niri's times SCALE.
move(){ echo "move $1 $2" >&3; sleep 0.3; }
click(){ echo "click ${1:-left}" >&3; sleep 0.3; }
scroll(){ echo "scroll $1" >&3; sleep 0.5; }
# Sent to niri itself: through sway the keys arrive with the wrong meaning.
key(){ wtype -s 300 -k "$1"; sleep 0.3; }
text(){ wtype -s 300 "$1"; sleep 0.3; }
# shot NAME ["X,Y WxH" in niri's coordinates]
shot(){ grim ${2:+-g "$2"} "$WORK/$1.png"; }
# A music player that is always playing, for the tests that want one.
start_player(){
    valac --pkg gio-2.0 -o "$WORK/fake-player" "$HERE/fakes/player.vala" 2>"$WORK/valac.log" \
        || { cat "$WORK/valac.log"; exit 1; }
    run player stdbuf -oL "$WORK/fake-player"
    sleep 1
}
# True if something of the island's is drawn there, in niri's coordinates: it isn't the colour of
# the bare desktop, which a corner shows.
pixel(){ grim -g "$1,$2 1x1" -t ppm - | tail -c 3 | od -An -tu1; }
covered(){ [ "$(pixel "$1" "$2")" != "$(pixel 5 600)" ]; }
memory(){ awk '/^Pss:/{p=$2} /^Rss:/{r=$2} END{printf "PSS %d kB, RSS %d kB", p, r}' \
    "/proc/$island_pid/smaps_rollup"; }
# Fails the test if the island complained about anything.
check_log(){
    kill -0 "$island_pid" 2>/dev/null || { echo "FAIL: the island is gone"; exit 1; }
    if grep -E "CRITICAL|WARNING" "$WORK/island.log" | grep -vE "Vulkan|cursor"; then
        echo "FAIL: warnings in $WORK/island.log"
        exit 1
    fi
}

. "$1"
exec 3>&-
