#!/bin/bash
# record.sh <scene a|b> <take name> [clock MMDDhhmmYYYY]: records the running app at 2880x1620, up to 60 fps, into $WORK/takes.
# Two scenes, because the live preview in Settings slows the whole app to 20 fps for as long as that window exists.
. "$(dirname "$0")/common.sh"; set -e
scene=$1; take=$2; clock=${3:-}
case $scene in a) secs=14; open="-openSettings YES -settingsPane agents";; b) secs=54; open="";; esac
mkdir -p "$WORK/tmp"; cp "$HERE/scenes/$scene.mouse" "$WORK/tmp/mouse.txt"; cp "$HERE/scenes/$scene.agents" "$WORK/tmp/agents.txt"
g put "$WORK/tmp/mouse.txt" "$WORK/tmp/agents.txt" "$HERE/guest-config.sh"
g run "for p in \$(pgrep -x demo-agents) \$(pgrep -x Agentshade) \$(pgrep -x 'System Settings'); do kill \$p; done; sleep 1
  ${clock:+sudo date $clock >/dev/null;} ~/demo/demo-agents clean; zsh /tmp/guest-config.sh
  echo version \$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' /Applications/Agentshade.app/Contents/Info.plist)
  open -a Agentshade ${open:+--args $open}; sleep 5; rm -f /tmp/rec.log /tmp/mouse.log /tmp/$take.mov
  open -n -g --stdout /tmp/rec.log --stderr /tmp/rec.log /Applications/Stage.app --args rec /tmp/$take.mov $secs 60 120
  for i in \$(seq 40); do grep -q -e first -e ERR /tmp/rec.log && break; sleep .25; done
  open -n -g --stdout /tmp/mouse.log /Applications/Stage.app --args drive /tmp/mouse.txt
  nohup ~/demo/demo-agents run /tmp/agents.txt > /tmp/agents.log 2>&1 &"
sleep "$secs"
g run "for i in \$(seq 200); do grep -q -e done -e ERR -e error /tmp/rec.log && break; sleep .5; done; cat /tmp/rec.log /tmp/agents.log /tmp/mouse.log" | tee "$WORK/takes/$take.log"
g get "/tmp/$take.mov" "$WORK/takes/$take.mov"
ffprobe -v error -select_streams v -show_entries stream=codec_name,width,height,nb_frames,duration -of csv "$WORK/takes/$take.mov"
