#!/bin/bash
# Publishes website/ to agentshade.coachsteff.live and checks the result. Run it after every release
# (the release pill must show the new version) and after any change in website/.
#   tools/deploy-website.sh            deploy and verify
#   tools/deploy-website.sh --check    verify only: live equals website/ and shows the version in build.sh
# Needs SSH access to the host alias in AGENTSHADE_WEB_TARGET's default (set up per Mac in ~/.ssh/config).
set -euo pipefail
cd "$(dirname "$0")/.."

TARGET="${AGENTSHADE_WEB_TARGET:-hostinger-web:/var/www/sites/agentshade.coachsteff.live/public/}"
URL="${AGENTSHADE_WEB_URL:-https://agentshade.coachsteff.live/}"
VERSION="$(sed -n 's/^VERSION="\(.*\)"/\1/p' build.sh)"

swift tools/badges.swift --check

if [[ "${1:-}" != "--check" ]]; then
  # A clone can name a check in its own git settings that has to say "GO:" before anything goes live.
  code=0; check="$(git config --get publish.check)" || code=$?
  if [[ $code -eq 0 ]]; then
    said="$(/usr/bin/env -i /bin/sh "$check" </dev/null)" && [[ "$said" == GO:* ]] ||
      { echo "Not deployed. ${said:-The check gave no answer: $check}" >&2; exit 1; }
  elif [[ $code -ne 1 ]]; then echo "Not deployed: git could not read its settings." >&2; exit 1
  fi
  rsync -rt --delete --exclude='.DS_Store' website/ "$TARGET"
fi

DIFF="$(rsync -rcn --delete --itemize-changes --exclude='.DS_Store' website/ "$TARGET")"
if [[ -n "$DIFF" ]]; then echo "Live site differs from website/:"; echo "$DIFF"; exit 1; fi

PAGE="$(curl -fsS "$URL")"
grep -q "v$VERSION" <<<"$PAGE" || { echo "Live page does not show v$VERSION"; exit 1; }
grep -q 'releases/latest/download/Agentshade.dmg' <<<"$PAGE" || { echo "Live page has no download link"; exit 1; }
echo "Website live and in step: $URL shows v$VERSION and the download link"
