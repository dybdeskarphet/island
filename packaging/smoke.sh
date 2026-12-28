#!/usr/bin/env bash
# Installs the package in /pkg into a clean Arch, Debian or Fedora, and starts the island on a
# screen nobody sees. It finds what build tests don't, such as a missing dependency. Run it in a
# container that is thrown away:
#   docker run --rm --cap-add=SYS_NICE -v "$PWD:/src:ro" -v "$PWD/dist:/pkg:ro" debian:trixie \
#       /src/packaging/smoke.sh
set -euo pipefail

# The second half, which runs on the private message bus.
if [ "${1:-}" = inside ]; then
    fail() {
        echo "smoke: $1" >&2
        cat /tmp/island.log /tmp/sway.log >&2
        exit 1
    }
    wait_for() {
        for _ in $(seq 60); do
            if "$@" > /dev/null 2>&1; then return 0; fi
            sleep 0.5
        done
        return 1
    }
    sway -c /tmp/sway.conf > /tmp/sway.log 2>&1 &
    wait_for test -S "$XDG_RUNTIME_DIR/wayland-1" || fail "sway did not start"
    # The private bus stands in for the system's as well.
    DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY=wayland-1 \
        island > /tmp/island.log 2>&1 &
    pid=$!
    wait_for island history || fail "the island did not answer"
    island toggle || fail "it could not be opened"
    sleep 3
    kill -0 "$pid" 2> /dev/null || fail "it stopped by itself"
    ! grep -q CRITICAL /tmp/island.log || fail "it logged a critical error"
    island quit
    wait "$pid" || fail "it did not quit cleanly"
    echo "smoke: started, opened and quit"
    exit 0
fi

# shellcheck source=/dev/null
. /etc/os-release
case $ID in
    arch)
        pacman -Syu --noconfirm sway dbus
        pacman -U --noconfirm /pkg/*.pkg.tar.zst
        ;;
    debian)
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends sway dbus /pkg/*.deb
        ;;
    fedora)
        dnf install -y sway dbus-daemon /pkg/*.rpm
        ;;
    *)
        echo "no package is made for $ID" >&2
        exit 1
        ;;
esac
island --version

export XDG_RUNTIME_DIR=/tmp/run HOME=/tmp/home SWAYSOCK=/tmp/run/sway.sock
export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman
mkdir -p "$XDG_RUNTIME_DIR" "$HOME"
chmod 700 "$XDG_RUNTIME_DIR"
echo 'output HEADLESS-1 resolution 800x600' > /tmp/sway.conf
dbus-run-session -- "$0" inside
