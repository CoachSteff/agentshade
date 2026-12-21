---
title: Backlog — agentshade
project: agentshade
next_id: 14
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
- Done when: no attached display in either display mode leaves the overlay hidden without a crash; starting work during display sleep opens no overlay; after wake a manual open and dismiss work normally. While showing, connecting, disconnecting or rearranging displays leaves one window per intended display, no retired windows, and Esc still dismisses the overlay.
- Notes: `Sources/App.swift` has a sleep check only in the idle path, an unchecked main-display fallback, and no display-change reconciliation. See Dayshade B-008 (commit `ee3da2a`) for lifecycle tests; AgentShade need not copy Dayshade's wallpaper observers.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

### B-005 Flush grouped notifications when the last agent stops  `P2`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when: if an eligible run stops while another is still working, exactly one grouped alert is delivered once all real agents stop, even if the last run is too short to announce; the next busy period starts with an empty batch, and quiet timeouts are not described as completed turns. No alert is posted if notifications are off or the away-only condition fails at delivery.
- Notes: code review of `Sources/App.swift` and `Sources/Agents.swift`: an empty eligible-finish list returns before the idle flush, so earlier completions can be omitted or carried into a later batch.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

### B-007 Add a local regression test runner  `P2`
- Added: 2026-12-21 · source: Dayshade B-009 and v1.7.0 `test.sh`, session 261220-tall-pearl
- Done when: `./test.sh` runs on a clean checkout with no dependencies beyond the documented macOS build tools; synthetic transcript fixtures verify a pending tool, an ended turn and Craft/Claude SDK deduplication without reading live transcripts, user defaults or a notes vault. A failing assertion makes the script exit nonzero; README explains how to run it.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

### B-008 Add a branded About pane to Settings  `P2`
- Added: 2026-12-21 · source: Dayshade B-010, session 261220-tall-pearl
- Done when: Settings › About is last and shares the same bundle-derived version, build, icon, attribution, GPL licence and clickable source/CoachSteff links as the menu's About entry; the About pane is readable in light and dark. Keep AgentShade's branding and licence, not Dayshade's licence text.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

### B-009 Make Explore usable with the keyboard and VoiceOver  `P2`
- Added: 2026-12-21 · source: Dayshade B-007, session 261220-tall-pearl
- Done when: without a mouse, a user can select a session, harness or model, read its details and return to work; VoiceOver exposes named targets, selection and status. Verify with demo agents and confirm Esc still dismisses and ordinary typing does not reach the underlying app.
- Notes: `Sources/Explore.swift` selects Canvas targets by hover/click; `Sources/App.swift` currently swallows unmodified key presses in Explore.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

### B-012 Offer a signed and notarised Mac download  `P2`
- Added: 2026-12-21 · source: Dayshade B-014, B-018, B-019 and B-022, session 261220-tall-pearl
- Done when: an explicit release build makes a Developer ID-signed, notarised and stapled DMG with an Applications link, while the ordinary local build still works without release credentials. A quarantined copy passes Gatekeeper and opens on a clean Apple-silicon macOS 15 install; demo overlay, Esc, menu bar and Settings work. The approved GitHub release serves a stable DMG URL and the README leads with that verified download while retaining source instructions.
- Decision: 2026-12-21 · Steff approved using the CS Workx Developer ID and Apple notarisation to publish the downloadable GitHub release.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

### B-006 Report render command errors without crashing or launching the app  `P3`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl; refined 2026-12-21 from Dayshade B-006
- Done when: a valid `--render out.png --size 640x400` writes a 640 × 400 PNG; a missing output path or missing, malformed, non-positive, non-finite or out-of-range `--size` value exits 2 with stderr; a failed write exits 1 with the destination and reason. Error cases produce no image, do not crash or open a window, and are covered by regression tests.
- Notes: the fresh build trapped with exit 133 on `--render invalid.png --size 1280`. `Sources/main.swift` indexes dimensions unchecked, falls through to normal launch if the output path is absent, and force-tries the write. Dayshade commit `c01231b` separates argument validation from rendering.
- Promoted: 2026-12-20 · by: 261220-tall-pearl

### B-010 Make Settings snapshots reliable in light and dark  `P3`
- Added: 2026-12-21 · source: Dayshade B-011, B-012 and B-013, session 261220-tall-pearl
- Done when: the same Settings pane and sidebar can be captured in both appearances without changing system appearance or leaving preference changes; snapshots use demo data and show legible labels, selection and controls when compared with app-window-only captures. Document the repeatable check without capturing the full desktop.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

### B-011 Draft a one-page AgentShade site using demo data  `P3`
- Added: 2026-12-21 · source: Dayshade B-013, B-017, B-019, B-021 and B-023, session 261220-tall-pearl
- Done when: a local static preview shows what AgentShade does, supported Macs, privacy, install instructions and the designed-by-coachsteff signature; hero and Explore images use demo agents and a made-up vault; layout and contrast are checked at 390 px and desktop widths in light and dark. Use source install until B-012 ships a verified download; do not deploy as part of this item.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

### B-013 Offer manual and automatic GitHub update checks  `P3`
- Added: 2026-12-21 · source: Dayshade B-020 and Steff's approval of manual and automatic checks, session 261220-tall-pearl
- Done when: the menu offers Check for Updates and Settings has an automatic-check toggle; when enabled, scheduled checks run at most once per 24 hours, and manual checks work with the toggle off. Checks request only the latest AgentShade release from GitHub and send no transcript, vault or calendar data. A newer version produces a notice linking to the release page without downloading or installing anything. Tests cover version comparison, scheduling, disabled automatic checks and failures; README replaces the no-network claim with what is requested and when.
- Promoted: 2026-12-21 · by: 261220-tall-pearl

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
