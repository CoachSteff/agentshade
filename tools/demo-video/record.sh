#!/bin/bash
# record.sh <scene a|b|c> <take name> [clock MMDDhhmmYYYY]: records the running app up to 60 fps, into $WORK/takes.
# APPEARANCE=dark records in dark mode (the second film); light is the default.
# Record scene c with the display at 1x (mode 1), the others at Retina (mode 2). Settings has its own scene, because the live preview in Settings slows the whole app to 20 fps for as long as that window exists.
. "$(dirname "$0")/common.sh"; set -e
scene=$1; take=$2; clock=${3:-}
case $scene in a) secs=11; open="-openSettings YES -settingsPane agents";; b) secs=59; open="";; c) secs=46; open="";; esac
mkdir -p "$WORK/tmp"; cp "$HERE/scenes/$scene.mouse" "$WORK/tmp/mouse.txt"; cp "$HERE/scenes/$scene.agents" "$WORK/tmp/agents.txt"
g put "$WORK/tmp/mouse.txt" "$WORK/tmp/agents.txt" "$HERE/guest-config.sh"
g run "for p in \$(pgrep -x demo-agents) \$(pgrep -x Agentshade) \$(pgrep -x 'System Settings'); do kill \$p; done; sleep 1
  ${clock:+sudo date $clock >/dev/null;} ~/demo/demo-agents clean; APPEARANCE=${APPEARANCE:-light} zsh /tmp/guest-config.sh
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
