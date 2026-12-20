---
title: Backlog — agentshade
project: agentshade
next_id: 7
last_groomed: 2026-12-15
---

## Doing

## Ready
### B-003 Keep pending tool runs visible for their full grace period  `P1`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when: synthetic Codex and Antigravity transcripts with a pending tool still report working at 11 minutes, stop after 15 minutes, and do not keep completed sessions visible past the 10-minute history window.
- Notes: a synthetic Codex scan showed a pending tool at 550 seconds but omitted one at 660 seconds; the file age filter runs before the pending-tool check in `Sources/Agents.swift`. The Antigravity transcript scan uses the same cutoff.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

### B-004 Keep the overlay state consistent when no display is available  `P2`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when: a test with no attached display covers both display modes without crashing or marking the overlay shown; starting work during display sleep opens no overlay; after wake a manual open and dismiss work normally.
- Notes: code review of `Sources/App.swift`: the agent-start trigger bypasses the display-sleep check; the main-display fallback indexes an empty list if no screen exists.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

### B-005 Flush grouped notifications when the last agent stops  `P2`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when: if an eligible run stops while another is still working, exactly one grouped alert is delivered once all real agents stop, even if the last run is too short to announce; the next busy period starts with an empty batch, and quiet timeouts are not described as completed turns. No alert is posted if notifications are off or the away-only condition fails at delivery.
- Notes: code review of `Sources/App.swift` and `Sources/Agents.swift`: an empty eligible-finish list returns before the idle flush, so earlier completions can be omitted or carried into a later batch.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

### B-006 Reject invalid render sizes without crashing  `P3`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when: `--render` accepts a valid `WxH` and produces a PNG of those dimensions; missing, malformed, non-positive, non-finite and out-of-range size arguments produce a concise stderr message and a normal nonzero exit without writing an image.
- Notes: the fresh build trapped with exit 133 on `--render invalid.png --size 1280`; `Sources/main.swift` indexes parsed dimensions without checking their count.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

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
