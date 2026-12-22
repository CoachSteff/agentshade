#!/bin/bash
# publish.sh <take A> <take B> <take C>: renders the film, loop, GIF and poster into website/media and docs/images, checks them and makes the contact sheets.
. "$(dirname "$0")/common.sh"; set -e; R="$HERE/../.."; M="$R/website/media"; mkdir -p "$M"
"$HERE/titles.sh" >/dev/null
python3 "$HERE/edit.py" "$1" "$2" "$3" "$M/agentshade-demo.mp4"
"$HERE/loop.sh" "$M/agentshade-demo.mp4" "$M/agentshade-loop.mp4" "$R/docs/images/agentshade-demo.gif"
cp "$WORK/poster.jpg" "$M/agentshade-demo-poster.jpg"
"$HERE/sheet.sh" "$M/agentshade-demo.mp4" "$WORK/sheet.png" 1 6; "$HERE/sheet.sh" "$R/docs/images/agentshade-demo.gif" "$WORK/sheet-gif.png" 1 5
for f in "$M/agentshade-demo.mp4" "$M/agentshade-loop.mp4" "$R/docs/images/agentshade-demo.gif"; do
  ffprobe -v error -show_entries stream=codec_type,codec_name,pix_fmt,width,height,avg_frame_rate:format=duration,size -of compact "$f"
done
python3 - "$M/agentshade-demo.mp4" "$M/agentshade-loop.mp4" <<'PY'
import sys
for f in sys.argv[1:]: d = open(f, "rb").read(); print(f.rsplit("/")[-1], "faststart", 0 < d.find(b"moov") < d.find(b"mdat"))
PY
