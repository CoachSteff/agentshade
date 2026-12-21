#!/bin/bash
# Keeps the Homebrew cask (CoachSteff/homebrew-tap, Casks/agentshade.rb) in step with the release.
# Run it after publishing a release, once its versioned DMG is on GitHub.
#   tools/update-cask.sh          set the cask's version and sha256 to the version in build.sh (checksum of
#                                 that release's Agentshade-<version>.dmg), commit and push to the tap
#   tools/update-cask.sh --check  only compare the cask on GitHub with the latest release; exit 1 on a mismatch
# AGENTSHADE_TAP_DIR is a local clone of the tap (default ~/Developer/homebrew-tap).
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="CoachSteff/agentshade"
TAP="CoachSteff/homebrew-tap"
TAP_DIR="${AGENTSHADE_TAP_DIR:-$HOME/Developer/homebrew-tap}"
VERSION="$(sed -n 's/^VERSION="\(.*\)"/\1/p' build.sh)"

if [[ "${1:-}" == "--check" ]]; then
  LATEST="$(curl -fsS "https://api.github.com/repos/$REPO/releases/latest" | sed -n 's/.*"tag_name": *"v\{0,1\}\([^"]*\)".*/\1/p' | head -1)"
  CASK="$(curl -fsS "https://raw.githubusercontent.com/$TAP/main/Casks/agentshade.rb")"
  CASK_VERSION="$(sed -n 's/^  version "\(.*\)"/\1/p' <<<"$CASK")"
  [[ -n "$LATEST" && -n "$CASK_VERSION" ]] || { echo "Could not read the latest release or the cask"; exit 1; }
  if [[ "$LATEST" != "$CASK_VERSION" ]]; then
    echo "Cask is at $CASK_VERSION, latest release is $LATEST"; exit 1
  fi
  SHA="$(curl -fsSL "https://github.com/$REPO/releases/download/v$LATEST/Agentshade-$LATEST.dmg" | shasum -a 256 | cut -d' ' -f1)"
  [[ "$SHA" == "$(sed -n 's/^  sha256 "\(.*\)"/\1/p' <<<"$CASK")" ]] || { echo "Cask checksum does not match Agentshade-$LATEST.dmg"; exit 1; }
  echo "Cask in step: $CASK_VERSION, checksum matches"
  exit 0
fi

[[ -d "$TAP_DIR/.git" ]] || { echo "No tap clone at $TAP_DIR (set AGENTSHADE_TAP_DIR)"; exit 1; }
git -C "$TAP_DIR" pull --ff-only -q
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
curl -fsSL -o "$WORK/a.dmg" "https://github.com/$REPO/releases/download/v$VERSION/Agentshade-$VERSION.dmg" \
  || { echo "Agentshade-$VERSION.dmg is not on the v$VERSION release yet"; exit 1; }
SHA="$(shasum -a 256 "$WORK/a.dmg" | cut -d' ' -f1)"

CASK_FILE="$TAP_DIR/Casks/agentshade.rb"
sed -i '' -e "s/^  version \".*\"/  version \"$VERSION\"/" -e "s/^  sha256 \".*\"/  sha256 \"$SHA\"/" "$CASK_FILE"
if git -C "$TAP_DIR" diff --quiet -- Casks/agentshade.rb; then echo "Cask already at $VERSION"; exit 0; fi
git -C "$TAP_DIR" commit -q -m "agentshade $VERSION" -- Casks/agentshade.rb
git -C "$TAP_DIR" push -q
echo "Cask set to $VERSION ($SHA) and pushed to $TAP"
