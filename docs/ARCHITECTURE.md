# How Agentshade works

A short map of the code for anyone changing it. Everything lives in `Sources/`; `build.sh` compiles it with `swiftc` into an app bundle, with no Xcode project and no packages.

| File | What it holds |
|---|---|
| `main.swift` | Command line test aids (`--scan`, `--render`, `--explore`, …), the app icon, and the app start |
| `App.swift` | `AppDelegate`: menu bar item, when to show and hide the overlay, overlay windows, notifications |
| `MainMenu.swift` | `MainMenu`: the never shown main menu that makes ⌘X, ⌘C, ⌘V, ⌘A, ⌘Z, ⌘W and ⌘Q work in Settings; it ignores every key while the overlay has them |
| `Agents.swift` | `TranscriptScanner` and `AgentMonitor`: which agents work, with which model, where |
| `MoreHarnesses.swift` | The scanner's readers for Cursor, opencode, Mistral Vibe and Aider, and `AiderProcesses`: the folders running Aiders work in |
| `DatabaseCopy.swift` | Reads another app's SQLite database through a clone, never the original |
| `HarnessList.swift` | Which harnesses Settings › Agents lists, and *Check for Harnesses* |
| `CustomHarness.swift` | Harnesses you add yourself: `CustomHarness` (saved), `AnyHarness` (what a session carries: built-in or your own), `HarnessProblem` (the check before one is added) and the scanner's reading of their folders |
| `Tokens.swift` | `TokenCounter` and `TokenLedger`: each session's token use, counted from its transcript; `TokenReadout` and `TokenSection`: the same in words and in Explore's panel |
| `Vault.swift` | `VaultReader` and `VaultMonitor`: a Markdown vault turned into a star map |
| `Scene.swift` | `SceneView` and `SceneRenderer`: everything drawn on the overlay |
| `Theme.swift` | The seven themes: colours, background layer, particle motion, path style, typeface |
| `Explore.swift` | `OverlayRoot` (hover, click, Return button) and `DetailPanel` |
| `Quiet.swift` | `QuietDetector`: calls, video and presentations, calendar meetings, quiet hours |
| `HotKey.swift` | Registers the shortcut through Carbon |
| `Shortcut.swift` | The shortcut model (keys, display string, reserved keys), the keyboard layout and `ShortcutController`, which swaps shortcuts and keeps the old one when macOS refuses |
| `ShortcutField.swift` | The recorder in Settings › Overlay |
| `Settings.swift` | `ShadeSettings` (saved), `ShadeState` (live), text styles, colour helpers |
| `SettingsView.swift` | The Settings window: Overlay, Quiet Times, Notifications, Look, Agents, General, About. Every setting is a `SettingRow` (label left, control right on one trailing edge, optional `Footnote` under it); `ToggleRow` and `SliderRow` build on it |
| `SettingsNavigation.swift` | `SettingsNavigation`: the pane Settings shows, which `openSettings(on:)` switches before bringing the window to the front, and whether its live preview animates |
| `AboutInfo.swift` | `AboutInfo`: name, version, build and copyright from the bundle's Info.plist, plus licence and links, shown by the About pane (the menu's About item opens Settings on it) |
| `FolderWalk.swift` | `FolderWalk`: finds recently written transcript files among thousands of old ones, with one `lstat` per file (B-062) |
| `TurningText.swift` | `TurningText`: the line around the dial as one outline shape made once and turned, so macOS does not cache a new bitmap per letter per frame (B-062) |
| `Display.swift` | `OverlayPlan`: which displays get an overlay window and which windows retire, from plain display IDs (no display, sleep, displays changing) |
| `Snapshot.swift` | `SettingsSnapshot`: the `-snapshotSettings` test aid, a window server picture of the Settings window, sharpened to twice the pixels on a non-Retina screen |
| `Notifications.swift` | `NotificationBatcher`: what to announce when agents stop, per session or once when all are done |
| `UpdateCheck.swift` | `AppVersion`, `UpdateCheck` (parsing, comparison, the daily schedule) and `UpdateChecker`: the update notice, from one GET to GitHub's latest release through an injectable `UpdateBackend`; never downloads |

## Knowing when agents work

`TranscriptScanner.scan` runs every two seconds on a background queue and takes about 70 ms on a busy Mac. It lists transcript files changed in the last ten minutes and reads only the tail of each, cached by modification date. Token counts are the exception: they need the whole file, once (see *Counting tokens*).

- **A session is working** when its transcript is still being written and its turn has not ended. Claude Code marks the end of a turn (`stop_reason: end_turn`, a `stop_hook_summary` line), Codex writes `task_complete`, Craft Agents ends on an assistant message without a tool, and so does Antigravity (a `PLANNER_RESPONSE` step without `tool_calls` in its brain transcript; its title comes from `annotations/<id>.pbtxt`). A mid-turn agent that falls silent still counts as working for a while (*Settings › Agents*); when its last step called a tool that has not answered yet, for up to 15 minutes, because long builds and tests write nothing. Claude Code subagents write to `<session>/subagents/`, and their writes count for the session that started them.
- **Harness.** Claude Code, Craft Agents and Yab all write to `~/.claude/projects`; the `entrypoint` field (`cli` and `claude-desktop` against `sdk-ts`) and the folder name tell them apart. Craft Agents also keeps its own `session.jsonl`, whose first line holds the model, the connection and `sdkSessionId`; the two are merged on that id, so a Craft session shows once with Craft's name and the SDK transcript's live activity.
- **Databases.** `cursor-agent` (one `store.db` per chat) and opencode (one `opencode.db`) write to SQLite in write-ahead-log mode. An immutable open would miss the log, where the newest writes are, and a normal one takes locks. `DatabaseCopy` clones the database and its log (`clonefile`, free on APFS), reads the clone and removes it, only when either file has changed.
- **opencode** 2 keeps sessions in `session_v2`, whose `time_busy` and `time_idle` say whether one works; version 1 uses `session`, `message` and `part`, where a reply that completed without calling a tool ends the turn. Versions before 1.2 (loose JSON files) are not read.
- **Cursor.** The `cursor-agent` database holds the chat's name and model as hex-encoded JSON and its messages as JSON. The app's transcripts name no model; that comes from `~/.cursor/ai-tracking` when it is there.
- **Mistral Vibe** rewrites `listing-summary.json` at every step, with the status, title and folder; the tool comes from the journal beside it.
- **Aider** has only a Markdown history per project. A `####` line starts a turn, the `> Tokens:` report ends it. Folders come from the process list and from other sessions' `cwd`; folders macOS guards are skipped.
- **Your own harnesses** reuse the Claude Code, Codex, Vibe and opencode readers on a folder you chose. They come after the built-in readers, and a file is known by its device and inode, so neither a link nor a folder inside `~/.claude/projects` shows a session twice: the one already found gets your harness's name instead. Craft Agents and Yab sessions keep theirs, because those are recognised by more than their format.
- Sessions of helpers (subagents) of these harnesses are not shown on their own.
- **Model family** comes from the model name (`ModelFamily.classify`), also from "provider/model" names, with an Ollama or LM Studio connection counting as local.
- `AgentMonitor` publishes the list on the main actor, keeps when each session started its current stretch (`workingSince`), and reports sessions that stop (`onFinished`) for notifications.

## Counting tokens

`TokenCounter` keeps a `TokenLedger` per transcript of a session on the rings: the running count, plus the byte up to which everything is counted. A scan reads only what was written after that byte, and only complete lines; a last line without its newline waits. So scanning the same data again adds nothing. A file that got shorter or has another inode is counted afresh. Lines without a usage record are skipped without parsing them, so the first read of a 100 MB transcript takes about 0.2 s, off the main thread.

- **Claude transcripts** (Claude Code, Yab, the Agent SDK, and Craft Agents through the SDK transcript it is merged with): `message.usage` on assistant lines. One API message is written as several lines, one per content block, each repeating the usage, so the last value per `message.id` counts, once. `input_tokens`, `output_tokens`, `cache_read_input_tokens` and `cache_creation_input_tokens` do not overlap; the other fields in `usage` only break them down. Subagents keep their own transcripts, which are not added in.
- **Codex**: `token_count` events, whose `info.total_token_usage` is the session's total so far. The latest one is the count; they are never added up. There `cached_input_tokens` is part of `input_tokens` and `reasoning_output_tokens` part of `output_tokens` (`total_tokens` is input plus output), so Agentshade shows Input without the cached part and leaves reasoning inside Output. `cache_write_input_tokens` was 0 in every rollout checked; it is treated as part of the input too, which keeps the total equal to Codex's own.
- **Everything else** has no `tokens` and reads *No token data*, never zero. Craft Agents' own `tokenUsage` header is not used: it does not match the usage records of the same session.

The parts always add up to the total. The chart draws the running total at each change, at most 240 points; past that, every other point is dropped.

## When the overlay appears

`AppDelegate.evaluate` runs every second (five times a second while the overlay is up).

- **Idle time** comes from `CGEventSource.secondsSinceLastEventType`, which needs no permission.
- **Shows by itself** when agents have worked at least the minimum time, you have been away long enough, nothing is paused, and `QuietDetector` finds no reason for quiet. *As soon as an agent starts* follows the same rules.
- **Quiet**: the microphone through CoreAudio (`DeviceIsRunningSomewhere`) and the camera through CoreMediaIO, both only when the call check is turned on (off by default), video and presentations through power assertions (`IOPMCopyAssertionsByProcess`) held by apps with a Dock icon, calendar events through EventKit. Agent apps and background tools such as `caffeinate` are ignored, because agents often keep the display awake themselves.
- **Windows.** One borderless `OverlayWindow` per display at screen-saver level, fading in over 0.9 s. It is a non-activating panel: macOS refuses to bring the app to the front when the overlay comes up by itself (no click or key press from you allows it), and an ordinary window would then leave every key you type with the app behind it. The panel takes the keys while that app stays in front. `OverlayHostingView` accepts the first mouse click, so one click works on every display. A local event monitor handles input: Esc always returns; in Explore mode other keys are swallowed (⌘ shortcuts pass, so copying works) and the mouse reaches the scene; otherwise any input returns.
- **The shortcut** is registered with `RegisterEventHotKey`, which needs no Accessibility permission. It is saved as a key code and Carbon modifiers (`settings.shortcut`; no modifiers means none). The default uses the physical key that types A in the current layout, found with `UCKeyTranslate`, so it works on AZERTY too. `ShortcutController` talks to a `HotKeyRegistrar`: a new shortcut is saved only after it registers; a reserved one (a fixed list plus the shortcuts turned on in System Settings, from `CopySymbolicHotKeys`) is never tried, and a refused one puts the previous one back and leaves a warning in `ShadeState.shortcutWarning`. Tests use a registrar that refuses. Carbon refuses a plain registration only for keys already registered in the same process; across processes it accepts both and both get every press. So `ShortcutController` first tries `kEventHotKeyExclusive`: macOS refuses that while another process holds the keys exclusively, the one clash it reports (*Another app already uses*). It then registers the keys plainly, sharing them as other apps expect. A plain holder in another app cannot be detected without new permissions or sending keys, so Settings › Overlay says so; [shortcut-clash.md](shortcut-clash.md) has the measurements.

## The scene

`SceneView` drives a `Canvas` from a `TimelineView` at 30 or 60 fps; `SceneRenderer.draw` paints one frame. `SceneMemory` carries what must survive between frames: smoothed session positions and fades, the rotation phase, and the clickable spots of the last frame.

Drawing order, back to front:

1. **Backdrop** in the theme's base colour, with three slow nebulae.
2. **Theme layer**: parchment edges, sunbeams, the light grid floor, light shafts, aurora curtains or a snowy Christmas night (`themeLayer`).
3. **Night sky**: the vault's stars, constellation lines and labels, or decorative stars (`vaultSky`, `stars`). Thousands of notes are batched into a few dozen paths by group, twinkle phase and brightness.
4. **Motes**: orbiting dust, rising embers or bubbles, wandering fireflies, falling snow or data.
5. **Rings**: models, harnesses and sessions, each with a sweeping lit arc and its name written along it; the outer dial with curved telemetry text.
6. **Light paths** from session to harness to model to core, as spirals, circuit traces or vines, with pulses flowing inward.
7. **The core**: 900 stars packed towards the middle of a turning sphere, flaring faster the more agents work.
8. **Nodes** and their labels, then the selection and hover rings.
9. **Words**: headline, counts, hint, clock, legend; then vignette and film grain.

Rings turn the same way at slightly different speeds, so the paths drift instead of tangling. Sessions are grouped in the harness ring's order, so each group starts beside its harness, and glide to new places when sessions come and go.

**Explore.** Each frame records its clickable spots in `SceneMemory.targets`. `OverlayRoot` hit-tests hover and clicks against them and passes the result back as `selection` and `hover`; the renderer dims everything outside the chosen chain. `DetailPanel` is ordinary SwiftUI on top of the canvas, so its text can be selected. The *Return to work* button always sits in the corner you chose (`settings.returnCorner`) with the same margins; what else lives there makes room: the clock moves down, the legend moves up, and a panel tall enough to reach the button slides just clear of it (`ReturnCorner.panelTop`).

**Text styles** run through `TextStyle.write`: Braille, Runes and Ogham are letter-for-letter Unicode transliterations (Apple Braille and Apple Symbols cover them on every Mac); an installed font is drawn as is. The clock, the legend and the way back always stay readable.

**Performance.** The full-screen overlay costs about 40% of one core at 30 fps (1.9.3 on a base M4 Mac mini with one display), and only while it is up. Never draw `Text` at an angle or size that changes every frame: macOS keeps a bitmap per glyph per angle, so the cache grows until the main thread is full; turn a `TurningText` outline instead (see [the performance report](performance-2026-12-23.md)). Glows are radial gradients rather than blur filters, and the many small shapes are batched into few paths. `drawingGroup` did not help, so it is not used. A `TimelineView` keeps drawing in a closed or covered window, so the app pauses the Settings preview (`SettingsPreview.runs`) whenever the window's occlusion state says it cannot be seen or the overlay covers its display.

## The night sky

`VaultReader.read` walks the vault (skipping hidden folders, templates, handovers and scripts) and groups notes by top folder; a folder holding only subfolders splits into them. The biggest group becomes the Milky Way when it holds at least 200 notes and 40% of the vault. Other groups get fixed spots clear of the band, the clock and the legend, newest notes nearest their heart. Constellation lines are the relative Markdown links between notes of the same group, cached per file. `VaultMonitor` rereads it every 30 seconds.

## Testing without a screen recording

`--render` and `--explore` draw frames through `ImageRenderer` with sample agents, `-snapshotSettings` saves a Settings pane, `--scan`, `--quiet` and `--hotkey` print what the app sees. All are listed in [command-line.md](command-line.md).
