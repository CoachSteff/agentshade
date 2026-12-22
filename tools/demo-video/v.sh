#!/bin/bash
# v.sh "<command>" ...: sends vnc.py commands to the connected client and waits until they are done.
. "$(dirname "$0")/common.sh"; m="mark $$-$RANDOM"
printf '%s\n' "$@" "$m" >> "$WORK/vnc.in"
for i in $(seq 240); do grep -q "$m" "$WORK/vnc.log" && exit 0; sleep .25; done; tail -3 "$WORK/vnc.log"; exit 1
