#!/bin/bash
# Starts the VM without a window; its VNC server is reachable from this Mac only.
. "$(dirname "$0")/common.sh"
if tart list | grep "local.*$VM " | grep -q running; then echo "$VM already runs; stop it first" >&2; exit 1; fi
nohup tart run --no-graphics --no-audio --no-clipboard --vnc-experimental "$VM" > "$WORK/tart.log" 2>&1 &
until grep -q "VNC server" "$WORK/tart.log"; do sleep 1; done
for i in $(seq 60); do "$HERE/g.sh" run 'pgrep -x Finder >/dev/null' 2>/dev/null && break; sleep 2; done
# Tart's VNC server can crash on a second connection, so one client stays connected and reads commands from a file (see v.sh).
: > "$WORK/vnc.in"; (tail -n +1 -f "$WORK/vnc.in" | python3 -u -I "$HERE/vnc.py" run) > "$WORK/vnc.log" 2>&1 &
