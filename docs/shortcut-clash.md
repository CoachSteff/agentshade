# Spike: a shortcut another app already holds (B-017)

Measured on 21 December 2026 on Steff's Mac (macOS 27, Apple silicon, AZERTY), with ⌃⌥⌘K (key code 40, Carbon modifiers 6400) only, never ⌃⌥⌘A, which her own copy holds. Every run held `/tmp/agentshade-app.lock`.

## What was run

- **Helper** `/tmp/b017/helper/hk.swift`, about 40 lines and never in the repo: an `NSApplication` with no Dock icon that calls `RegisterEventHotKey(40, 6400, …, GetApplicationEventTarget(), options, &ref)`, logs the status, and logs every `kEventHotKeyPressed`. `--exclusive` passes `kEventHotKeyExclusive`, `--twice` registers the keys a second time in the same process, and `--probe` tries the detection APIs below. Built with `swiftc -O hk.swift -o hk`.
- **Test build**: `build/Agentshade.app` copied to `/tmp/b017/AgentshadeTest.app`, with `CFBundleIdentifier` set to `io.github.coachsteff.agentshade.b017test` (PlistBuddy) and re-signed ad hoc, so it has its own defaults and Steff's `settings.v1` is never read or written. Its shortcut was saved with `defaults write io.github.coachsteff.agentshade.b017test settings.v1 -data <hex of {"shortcut":{"keyCode":40,"modifiers":6400}}>`.
- **Presses**: `osascript -e 'tell application "System Events" to key code 40 using {control down, option down, command down}'`.
- **Who got it**: the helpers' logs; for the test build, whether it had overlay windows at screen-saver level afterwards (`CGWindowListCopyWindowInfo`, owner PID and layer only, which needs no permission).
- **What Settings said**: the accessibility tree of the test build's Settings window (`AXUIElementCreateApplication`), after recording keys with `AXPress` on the shortcut field.

## Results

| Case | Return codes | Who gets the press |
|---|---|---|
| Same process, registered twice (`hk probe 40 6400 1 --twice`) | first 0, second −9878 (`eventHotKeyExistsErr`) | n/a |
| Helper, then helper, both plain | 0 and 0 | **both**, every press; the first alone after the second quit |
| Test build first, helper second, both plain | 0 and 0 (the build showed no warning) | **both**: the helper logged it and the overlay came up |
| Helper first, test build second, both plain | 0 and 0 | **both** |
| Plain first, exclusive second | 0 and 0 | the **exclusive** one only |
| Exclusive first, plain second | 0 and 0 | the **exclusive** one only |
| Exclusive first, exclusive second | 0, then **−9878** | the first only |

Without the exclusive option macOS never refuses keys another process holds, and every holder gets every press. The one refusal across processes is an exclusive registration against another exclusive holder, as `CarbonEvents.h` documents for `kEventHotKeyExclusive`. A plain registration beside an exclusive holder succeeds and never gets a press.

**While another process holds the keys (plainly or exclusively), the shortcut recorder never receives them**: the window server hands the press to the holder, so recording ⌃⌥⌘K in Settings did nothing until other keys were pressed. With no holder, recording ⌃⌥⌘K worked and the overlay answered to it.

## Can another process's keys be detected?

| Candidate | Result |
|---|---|
| `CopySymbolicHotKeys` | Lists only the system's symbolic shortcuts (233 entries here). With the helper holding ⌃⌥⌘K, a second process found 0 matching entries. Agentshade already uses it for System Settings shortcuts. |
| Carbon event status | `RegisterEventHotKey` returns 0 beside a plain holder. There is no public call that lists or queries other processes' hot keys. |
| `kEventHotKeyExclusive` | Returns −9878 when another process holds the keys exclusively. Public, no permission, no keystrokes. It cannot see a plain holder. |
| `NSEvent` global monitors | Key events need Accessibility, only arrive when someone actually presses the keys, and do not say who else reacted. |
| Listen-only `CGEventTap` | Needs Input Monitoring (the helper only created one because it inherited the terminal's grant), needs a real press, and cannot attribute it to a holder. |

## Decision

**Detect what macOS reports, and say honestly that the rest cannot be detected.**

- `ShortcutController` tries new keys with `kEventHotKeyExclusive` first. A refusal followed by a successful plain registration means another app holds them exclusively. Then Settings says *Another app already uses ⌃⌥⌘K* (true) and the previous shortcut stays, or at launch *…so it does nothing here. Choose other keys.* (verified live against the exclusive helper).
- When the exclusive try succeeds, it is released and the keys are registered plainly. So Agentshade shares them as other apps expect and never silently takes keys away from another app.
- A refusal of the plain registration is this app's own (−9878 for keys it already holds). It now reads *macOS did not accept ⌃⌥⌘K*, never "another app".
- A plain holder in another app cannot be detected without new permissions or sending keys, so Settings › Overlay says: *macOS does not tell apps about most other apps' shortcuts: if the overlay does not respond, choose other keys.* [settings.md](settings.md#shortcut) and [ARCHITECTURE.md](ARCHITECTURE.md) say the same.
