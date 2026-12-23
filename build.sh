#!/bin/bash
# Builds "Agentshade.app" into ./build, signed ad hoc for local work.
#   ./build.sh install           also copy it to ~/Applications and launch it
#   ./build.sh release           sign with Developer ID, notarize and staple; makes build/Agentshade.dmg,
#                                build/Agentshade-<version>.dmg and build/Agentshade-<version>.zip
#   ./build.sh release install   both
# Release needs AGENTSHADE_SIGN_IDENTITY and AGENTSHADE_NOTARY_PROFILE, from the environment or from .release.env
# (see docs/building.md, "Release build").
set -euo pipefail
cd "$(dirname "$0")"

RELEASE=0; INSTALL=0
for arg in "$@"; do
  case "$arg" in
    release) RELEASE=1 ;;
    install) INSTALL=1 ;;
    *) echo "Unknown argument: $arg (use release and/or install)" >&2; exit 2 ;;
  esac
done

if [[ $RELEASE == 1 ]]; then
  # The environment wins over .release.env, a git-ignored file that sets the same two variables.
  SIGN_IDENTITY="${AGENTSHADE_SIGN_IDENTITY:-}"
  NOTARY_PROFILE="${AGENTSHADE_NOTARY_PROFILE:-}"
  if [[ -f .release.env ]]; then source ./.release.env; fi
  SIGN_IDENTITY="${SIGN_IDENTITY:-${AGENTSHADE_SIGN_IDENTITY:-}}"
  NOTARY_PROFILE="${NOTARY_PROFILE:-${AGENTSHADE_NOTARY_PROFILE:-}}"
  MISSING=""
  [[ -n "$SIGN_IDENTITY" ]] || MISSING=" AGENTSHADE_SIGN_IDENTITY"
  [[ -n "$NOTARY_PROFILE" ]] || MISSING="${MISSING:+$MISSING and} AGENTSHADE_NOTARY_PROFILE"
  if [[ -n "$MISSING" ]]; then
    echo "A release build needs$MISSING, set in the environment or in .release.env (see docs/building.md, \"Release build\")." >&2
    exit 1
  fi
fi

VERSION="1.9.0"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
APP="build/Agentshade.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -swift-version 5 -target arm64-apple-macos15 \
  -o "$APP/Contents/MacOS/Agentshade" Sources/*.swift

# The icon is drawn by the app itself; regenerate it with: build/Agentshade.app/Contents/MacOS/Agentshade --icon Resources/icon-1024.png
[[ -f Resources/icon-1024.png ]] || "$APP/Contents/MacOS/Agentshade" --icon Resources/icon-1024.png
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/icon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) Resources/icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Agentshade</string>
  <key>CFBundleDisplayName</key><string>Agentshade</string>
  <key>CFBundleIdentifier</key><string>io.github.coachsteff.agentshade</string>
  <key>CFBundleExecutable</key><string>Agentshade</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Steff Vanhaverbeke. Free software under the GNU GPL v3 or later.</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSCalendarsFullAccessUsageDescription</key><string>Agentshade checks whether you are in a meeting, so it never covers your screen during one. Nothing leaves your Mac.</string>
  <key>NSCalendarsUsageDescription</key><string>Agentshade checks whether you are in a meeting, so it never covers your screen during one. Nothing leaves your Mac.</string>
</dict>
</plist>
PLIST

if [[ $RELEASE == 1 ]]; then
  codesign --force --options runtime --timestamp \
    --entitlements Resources/Agentshade.entitlements \
    --sign "$SIGN_IDENTITY" "$APP"
  codesign --verify --deep --strict --verbose=2 "$APP"
  ZIP="build/Agentshade-$VERSION.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  xcrun stapler validate "$APP"
  # Zip again so the download carries the stapled ticket and opens offline.
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  spctl --assess --type execute -vv "$APP"

  # The download most people get: a disk image with Agentshade and a shortcut to Applications to drag it onto.
  DMG="build/Agentshade-$VERSION.dmg"
  STAGE=build/dmg
  rm -rf "$STAGE" "$DMG"
  mkdir -p "$STAGE"
  ditto "$APP" "$STAGE/Agentshade.app"
  ln -s /Applications "$STAGE/Applications"
  hdiutil create -volname "Agentshade" -srcfolder "$STAGE" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$DMG" >/dev/null
  rm -rf "$STAGE"
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
  spctl --assess --type open --context context:primary-signature -vv "$DMG"
  # The same image under the fixed name the download link points at (releases/latest/download/Agentshade.dmg).
  cp "$DMG" build/Agentshade.dmg
  echo "Built, notarized and stapled $APP; release files build/Agentshade.dmg, $DMG and $ZIP"
else
  codesign --force --sign - "$APP"
  echo "Built $APP"
fi

if [[ $INSTALL == 1 ]]; then
  mkdir -p ~/Applications
  pkill -x "Agentshade" || true
  rm -rf ~/Applications/"Agentshade.app"
  cp -R "$APP" ~/Applications/
  open ~/Applications/"Agentshade.app"
  echo "Installed to ~/Applications and launched"
fi
