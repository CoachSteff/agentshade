---
title: Backlog — agentshade
project: agentshade
next_id: 3
last_groomed: 2026-12-15
---

## Doing

## Ready

## Open

## Blocked

## Done
### B-002 Add a Christmas theme  `P2`
- Added: 2026-12-19 · source: Steff
- Done when: `--render --theme christmas` draws the theme with the legend and captions readable, and Settings › Look lists it.
- Done: 2026-12-19 · evidence: 2560x1600 render checked by eye; Look pane snapshot shows the seventh card; frame time level with aurora (0.28 s against 0.27 s).
- Released: v1.2.0

### B-001 Bring the repo to the public-repo standard and switch to releases  `P2`
- Added: 2026-12-13 · source: Steff, rule R27 and the public-repo standard (session 261213-ivory-flint)
- Done when:
  1. The `go-public` skill's scan (secrets in tree and history, client and partner names, names of Steff's other apps, home paths) finds nothing, or what it found is removed.
  2. The existing copyleft licence stays (Steff, 13 Dec 2026: keep GPL/AGPL), in the name of Steff Vanhaverbeke, and `gh repo view --json licenseInfo` names it.
  3. `TRADEMARKS.md` reserves the CoachSteff name, logos, marks and the "Designed by CoachSteff" signature; bundled third-party code carries its own licence file, checked on its registry.
  4. `CONTRIBUTING.md` and a notice under the README title say: an example for educational purposes, copy and adapt freely, no issues or pull requests; GitHub issues are switched off.
  5. `CHANGELOG.md` follows Keep a Changelog, the manifest carries the version, and a first annotated tag with a GitHub release exists (`release` skill); `AGENTS.md` points to the release process.
- Notes: do this the next time someone works on this repo (Steff, 13 Dec 2026: no big-bang rollout). Reference: CoachSteff/designed-by-coachsteff.
- Done: 2026-12-15 · evidence: scan of tree and history found no secrets, emails or home paths; `LICENSE` (GPL-3.0) unchanged; `TRADEMARKS.md`, `CONTRIBUTING.md`, README notice, `CHANGELOG.md` in Keep a Changelog, tags v1.0.1 and v1.1.0 with GitHub releases, issues off.
- Released: v1.1.0

## Dropped
