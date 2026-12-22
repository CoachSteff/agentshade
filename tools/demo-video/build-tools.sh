#!/bin/bash
# Builds the guest tools (for macOS 15, the guest's version) and copies them into the running VM.
. "$(dirname "$0")/common.sh"; set -e; B="$WORK/bin"
for t in stage demo-agents mode; do swiftc -O -suppress-warnings -target arm64-apple-macos15.0 "$HERE/$t.swift" -o "$B/$t"; done
rm -rf "$B/Stage.app"; mkdir -p "$B/Stage.app/Contents/MacOS"; cp "$B/stage" "$B/Stage.app/Contents/MacOS/Stage"
/usr/libexec/PlistBuddy -c "Add CFBundleIdentifier string local.demo.stage" -c "Add CFBundleExecutable string Stage" -c "Add CFBundleName string Stage" \
  -c "Add CFBundlePackageType string APPL" -c "Add LSUIElement bool true" -c "Add LSMinimumSystemVersion string 15.0" "$B/Stage.app/Contents/Info.plist" >/dev/null
codesign -s - -f "$B/Stage.app" 2>/dev/null; COPYFILE_DISABLE=1 tar czf "$B/stage.tgz" -C "$B" Stage.app
g put "$B/demo-agents" "$B/mode" "$B/stage.tgz" "$HERE/guest-setup.sh" "$HERE/guest-install.sh"
# The guest's Screen Recording grant belongs to this exact copy of Stage.app, so an installed one stays.
g run '[ -d /Applications/Stage.app ] || tar xzf /tmp/stage.tgz -C /Applications; mkdir -p ~/demo; cp /tmp/demo-agents /tmp/mode ~/demo/'
