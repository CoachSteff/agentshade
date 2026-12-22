#!/bin/zsh
# Runs in the VM: replaces the app with the latest PUBLIC release, downloaded there and quarantined like a browser download.
set -e
for p in $(pgrep -x Agentshade || true); do kill $p; done; sleep 1
rm -rf /Applications/Agentshade.app /tmp/Agentshade.dmg
curl -fsSL -o /tmp/Agentshade.dmg https://github.com/CoachSteff/agentshade/releases/latest/download/Agentshade.dmg
xattr -w com.apple.quarantine "0081;$(printf %x $(date +%s));Safari;" /tmp/Agentshade.dmg
hdiutil attach -nobrowse -noverify -mountpoint /tmp/as /tmp/Agentshade.dmg >/dev/null
ditto /tmp/as/Agentshade.app /Applications/Agentshade.app; hdiutil detach /tmp/as >/dev/null
/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" /Applications/Agentshade.app/Contents/Info.plist
xattr -p com.apple.quarantine /Applications/Agentshade.app
spctl --assess --type execute -vv /Applications/Agentshade.app
