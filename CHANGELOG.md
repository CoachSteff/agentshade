# Changelog

Everything that ships in Agentshade, newest first. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [Semantic Versioning](https://semver.org).
Each line since 1.1.0 ends with its backlog item. Entries before that predate the backlog.

## [Unreleased]

## [1.9.3] - 2026-12-24

### Fixed

- The shade no longer slows down while it is up: after a few minutes it took a full processor core and the picture stuttered. It now stays smooth at about half a core, and finding your agents costs less when you have thousands of old sessions (B-062).

### Changed

- Open source with a single author, open to input: bug reports, ideas and harness recipes are welcome in the feedback channel and credited here when they ship, as `(reported by @handle, feedback #N)` or `(idea by @handle, feedback #N)`; code pull requests are not merged (B-067).

## [1.9.2] - 2026-12-23

### Changed

- The check for a call (microphone or camera in use) is now off by default and runs only if you turn it on in Settings › Quiet Times. It was on by default before, so if you had it on and want to keep it, turn it on once after updating (B-054).
- The website no longer says that only the macOS version is open source (B-055).

## [1.9.1] - 2026-12-23

### Fixed

- When the shade comes up by itself, your first click opens what you click on, on every display, and the keys you type stay on the shade: before, they went to the app behind it until you clicked (B-048).
- Closing the shade gives the front back to the app you were in, also when Settings is open behind it (B-048).
- Explore panels show every label and value on Retina displays with macOS 15; one or two could stay empty (B-047).
- The live preview in Settings stops drawing when the window is closed, minimised or covered, so the shade keeps its full frame rate and Agentshade uses less power (B-049).
- ⌘C copies the text you selected in an Explore panel (B-050).
- Cut, copy, paste, select all and undo work in the text fields in Settings, and ⌘W closes the window and ⌘Q quits Agentshade from there (B-051).

### Added

- A 40-second demo video on the website and a 10-second GIF at the top of the README, recorded from the real app with demo agents (B-033).

### Changed

- The README is short again: settings, file locations, privacy, the command line and building each have their own page in [docs/](docs/README.md), which the website links too. Release builds read the signing identity and notary profile from the environment or a git-ignored `.release.env` (B-053).

## [1.9.0] - 2026-12-22

### Added

- Settings › General has a Check Now button below "Check for updates automatically": the same check as Check for Updates… in the menu, whether the automatic check is on or off (B-040).
- Choose which corner holds the Return to work button while you explore: Settings › Overlay › Screens and coming back. Top right stays the default (B-024).
- Explore shows how many tokens a session has used: the total, a small chart over the session's lifetime, and the split into input, output, cache read and cache write. It counts Claude Code, Codex, and Craft Agents and Yab sessions that run on Claude; sessions that record no usage say "No token data" (B-025).
- Cursor, opencode, Mistral Vibe and Aider are built in: their sessions show in the rings with title, activity and model, and Settings › Agents lists each once it has run on your Mac (B-023).
- Settings › Agents has Check for Harnesses: it looks again for harnesses you installed since, without a restart, and keeps what you turned off (B-023).
- Model names written as "provider/model", such as openrouter/anthropic/claude-sonnet-4.5, land in the right model family (B-023).
- Add your own harness in Settings › Agents: give it a name, a symbol and the folder it writes its transcripts in (Claude Code, Codex, Mistral Vibe or opencode format), and it gets its own place on the harness ring (B-026).

## [1.8.0] - 2026-12-22

### Added

- "Send Feedback…" in the menu and a Feedback link in Settings › About open a new bug report in the public feedback repository, with Agentshade, its version and the macOS version filled in (B-027).
- The README, CONTRIBUTING and the website point to [CoachSteff/feedback](https://github.com/CoachSteff/feedback) for bug reports and ideas; code contributions are still not taken (B-027).
- `tools/launch-stats.sh` prints stars, downloads per release and the website's page views per day; the website's visitor log holds no IP addresses and is kept 90 days (B-031).

### Changed

- One tagline everywhere: "An idle screen for your Mac that shows your AI agents at work", in the README, the website, the About pane, the GitHub description and the Homebrew cask (B-029).
- The website's header shows only the CoachSteff.live logo; "Sign in" and "Start free" moved to the footer, and every "Download for Mac" says "No account needed" (B-030).
- TRADEMARKS.md names the brand bar logo files it reserves, instead of saying the repository ships no logo (B-032).

## [1.7.0] - 2026-12-21

### Added

- The website's top picture shows the shade itself running, drawn from the app's own renderer; the story of agents starting and finishing moved to its own section further down (B-019).
- The website's story section plays a short story of agents starting in different apps and the shade coming up, changing and fading back; with reduced motion it stays a still picture (B-018).
- `--render` takes `--time`, `--phase` and `--layer` to draw one moment or one layer of the map (B-019).
- `--render` takes `--agents` and `--done` to draw a chosen set of sample sessions, working or finished (B-018).

### Changed

- Every Settings pane lines up its controls on the right, label on the left and explanation underneath, like Dayshade (B-020).

## [1.6.1] - 2026-12-21

### Fixed

- The shortcut warning only says another app uses the keys when macOS reports it; otherwise it says macOS did not accept them, and Settings › Overlay explains that most other apps' shortcuts cannot be seen, so choose other keys if the overlay does not respond (B-017).

## [1.6.0] - 2026-12-21

### Added

- Install and update with Homebrew: `brew install --cask coachsteff/tap/agentshade`, then `brew upgrade --cask agentshade`; the cask lives in the public CoachSteff/homebrew-tap and `tools/update-cask.sh` bumps it after each release (B-014).
- Choose your own keys for showing and hiding the overlay in Settings › Overlay, or clear them; the change applies at once, the menu shows the keys, and a shortcut macOS keeps for itself is refused with a warning (B-016).
- Explore works without a mouse: Tab, Shift-Tab and the arrow keys move between sessions, harnesses and models, Return or Space opens the details, Esc closes them and then Explore; VoiceOver reads every target with its name, status and selection (B-009).
- `--explore` takes `--focus` to draw the keyboard focus ring in a picture (B-009).

### Changed

- About Agentshade in the menu opens Settings on the About pane and brings it to the front, instead of the separate standard About window (B-015).

### Fixed

- `--render` and `--explore` no longer crash or open the app on a bad `--size` or a missing output path: they exit 2 with a one-line message, and exit 1 naming the file when it cannot be written (B-006).

## [1.5.1] - 2026-12-21

### Changed

- The automatic update check is now off by default; turn it on in Settings › General. Check for Updates… in the menu works either way (B-013).

## [1.5.0] - 2026-12-21

### Added

- Check for Updates… in the menu and a daily automatic check (Settings › General, on by default): one request to GitHub for the latest release number; a newer version shows a notice in the menu and in Settings › About linking to the release page, and nothing is downloaded or installed (B-013).

### Changed

- README and website say exactly what the update check sends, instead of claiming the app has no network code (B-013).

## [1.4.0] - 2026-12-21

### Added

- A signed and notarised download: `Agentshade.dmg` on every GitHub release, linked at the top of the README; `./build.sh release` makes it (B-012).
- A website at https://agentshade.coachsteff.live, in the style of Dayshade's, with pictures made from sample agents and a made-up vault (B-011).

## [1.3.0] - 2026-12-21

### Added

- An About pane at the end of Settings, with version, build, licence and links, sharing its facts with the menu's About window (B-008).

### Fixed

- Codex and Antigravity agents waiting on a long tool run (a build, tests) now stay at work for the full 15 minutes instead of dropping out after 10 (B-003).
- The overlay no longer crashes or opens with no display or while displays sleep, and it follows displays that are connected, removed or rearranged while it shows (B-004).
- With grouped notifications, one alert now arrives when the last agent stops and lists every run of that stretch, even if the last run was too short to announce; runs that went quiet are no longer called done (B-005).

## [1.2.0] - 2026-12-19

### Added

- A seventh theme, Christmas Eve: fairy lights, decorated firs on snowy hills and quiet snowfall (B-002).

## [1.1.0] - 2026-12-15

### Added

- `TRADEMARKS.md`: the CoachSteff brand is reserved, the code stays under the GPL, no third-party code is bundled (B-001).
- `CONTRIBUTING.md` and a notice under the README title: an educational example, copy and adapt freely, no issues or
  pull requests (B-001).

### Changed

- README top: icon, link to coachsteff.live, badges for release, licence, brand, purpose and contributions (B-001).
- `CHANGELOG.md` follows Keep a Changelog; `AGENTS.md` points to the release process; GitHub issues and projects are
  switched off (B-001).
- The app reports version 1.1.0 (B-001).

## [1.0.1] - 2026-11-28

### Fixed

- No more "All done" while an agent is still busy. A tool that is still running (a long build, tests, a download) now keeps the agent at work for up to 15 minutes of silence, Claude Code subagents count as work for their session, and Antigravity's brief pauses between steps no longer read as the end of a turn.
- Antigravity is seen again. Newer versions keep a readable step-by-step transcript per conversation, so Agentshade now shows its model, the conversation title and what it is doing, and knows when a turn has ended. Older conversation files are still recognised by their timestamp.

## [1.0.0] - 2026-11-27

The first release.

### Added

- Knows when agents work in Claude Code, Codex, Craft Agents, Antigravity, Gemini CLI, Yab and other Claude Agent SDK apps, by reading their transcripts. No hooks, plug-ins or permissions.
- A full-screen overlay with a star-cluster core inside rings of models, harnesses and sessions, light paths with flowing pulses, a turning dial and a legend.
- Explore it: hover and click any part to light up its chain and open a panel with selectable details and buttons to open the app, the project folder or the transcript. Esc, the Return button or ⌃⌥⌘A takes you back.
- Your notes vault as the night sky: folders become constellations linked by your real links, the biggest folder a Milky Way, fresh notes flare up.
- Six themes: Deep Space, Elder Lore, Living Forest, Neon Grid, Deep Ocean and Northern Lights.
- Text styles that hide names in plain sight: Braille, Runes, Ogham or any installed font.
- Appears when you step away (after 2 minutes by default) or when an agent starts, optionally only for longer runs; Pause for 1 Hour in the menu.
- Quiet times: never by itself during calls, videos and presentations, calendar meetings or set hours.
- Notifications and a chime when agents finish, per session or once all are done.
- The ⌃⌥⌘A shortcut follows your keyboard layout, AZERTY included.
- Settings window with a live preview: Overlay, Quiet Times, Notifications, Look, Agents and General.
- Released under the GNU GPL v3 or later.

[Unreleased]: https://github.com/CoachSteff/agentshade/compare/v1.9.3...HEAD
[1.9.3]: https://github.com/CoachSteff/agentshade/compare/v1.9.2...v1.9.3
[1.9.2]: https://github.com/CoachSteff/agentshade/compare/v1.9.1...v1.9.2
[1.9.1]: https://github.com/CoachSteff/agentshade/compare/v1.9.0...v1.9.1
[1.9.0]: https://github.com/CoachSteff/agentshade/compare/v1.8.0...v1.9.0
[1.8.0]: https://github.com/CoachSteff/agentshade/compare/v1.7.0...v1.8.0
[1.7.0]: https://github.com/CoachSteff/agentshade/compare/v1.6.1...v1.7.0
[1.6.1]: https://github.com/CoachSteff/agentshade/compare/v1.6.0...v1.6.1
[1.6.0]: https://github.com/CoachSteff/agentshade/compare/v1.5.1...v1.6.0
[1.5.1]: https://github.com/CoachSteff/agentshade/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/CoachSteff/agentshade/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/CoachSteff/agentshade/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/CoachSteff/agentshade/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/CoachSteff/agentshade/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/CoachSteff/agentshade/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/CoachSteff/agentshade/releases/tag/v1.0.1
[1.0.0]: https://github.com/CoachSteff/agentshade/commit/cb840e4
