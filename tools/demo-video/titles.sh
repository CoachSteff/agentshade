#!/bin/bash
# Draws the captions and the end card to $WORK/titles as transparent 1920x1080 PNGs.
. "$(dirname "$0")/common.sh"; mkdir -p "$WORK/titles"
for t in c1 c2 c3 c7 c4 c5 c6 end; do
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --user-data-dir="$WORK/tmp/chrome" --allow-file-access-from-files --hide-scrollbars \
    --default-background-color=00000000 --window-size=1920,1080 --force-device-scale-factor=1 --screenshot="$WORK/titles/$t.png" "file://$HERE/titles.html#$t" 2>/dev/null
done; ls "$WORK/titles"
