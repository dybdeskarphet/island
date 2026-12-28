#!/usr/bin/env bash
# Runs a test script against an island on a screen nobody sees, with its own message bus, sound
# server and fake system services.
#   nix build && nix develop .#sandbox -c tests/sandbox/run.sh tour
# Takes a script or the name of one in scripts/. ISLAND, SCALE and EXTRA (JSON laid over the
# config) may be set.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
script=${1:?usage: run.sh SCRIPT}
[ -f "$script" ] || script=$HERE/scripts/$1.sh

# Not under TMPDIR: nix develop removes its own on the way out, screenshots and all.
WORK=$(mktemp -d /tmp/island-sandbox.XXXXXX)
export HERE ROOT WORK
export ISLAND=${ISLAND:-$ROOT/result/bin/island}
[ -x "$ISLAND" ] || { echo "no island at $ISLAND: run nix build first" >&2; exit 1; }

echo "screenshots and logs: $WORK"
exec dbus-run-session -- bash "$HERE/session.sh" "$script"
