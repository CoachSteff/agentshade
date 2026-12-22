<p align="center">
  <img src="Resources/icon-1024.png" alt="Agentshade icon" width="128">
</p>

<h1 align="center">Agentshade</h1>

<p align="center">
  An idle screen for your Mac that shows your AI agents at work. By Steff Vanhaverbeke, <a href="https://coachsteff.live">CoachSteff.live</a>.<br>
  Website: <a href="https://agentshade.coachsteff.live">agentshade.coachsteff.live</a>
</p>

<p align="center">
  <!-- badges:start -->
  <a href="https://github.com/CoachSteff/agentshade/releases"><img alt="Release" src="https://img.shields.io/github/v/release/CoachSteff/agentshade?label=release"></a>
  <a href="LICENSE"><img alt="Licence of the macOS code: GPL-3.0-or-later (the coming Windows version is not open source)" src="https://img.shields.io/badge/macOS%20code-GPL--3.0--or--later-blue"></a>
  <a href="TRADEMARKS.md"><img alt="Brand: all rights reserved" src="https://img.shields.io/badge/brand-all%20rights%20reserved-393939"></a>
  <a href="CONTRIBUTING.md"><img alt="Purpose of the macOS code: educational example" src="https://img.shields.io/badge/purpose-educational%20example%20%28macOS%29-393939"></a>
  <a href="CONTRIBUTING.md"><img alt="Contributions: not accepted" src="https://img.shields.io/badge/contributions-not%20accepted-393939"></a>
  <br>
  <img alt="macOS 15+" src="https://img.shields.io/badge/macOS-15%2B-000000?logo=apple&logoColor=white">
  <img alt="Swift and SwiftUI" src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white">
  <a href="CHANGELOG.md"><img alt="Keep a Changelog" src="https://img.shields.io/badge/changelog-keep%20a%20changelog-393939"></a>
  <!-- badges:end -->
</p>

<p align="center">
  <img src="docs/images/agentshade-demo.gif" alt="Agentshade in ten seconds: AI agents start working, you step away and the shade appears, a click on an agent shows what it is doing, and every agent is marked done" width="720">
</p>

## Download

**[Download Agentshade for macOS](https://github.com/CoachSteff/agentshade/releases/latest/download/Agentshade.dmg)** (macOS 15 Sequoia or later, Apple silicon). The app is signed with the Developer ID of CS Workx (BE) and notarized by Apple.

1. Open `Agentshade.dmg` and drag **Agentshade** onto the **Applications** shortcut.
2. Open Agentshade from Applications. macOS asks once whether you want to open an app downloaded from the internet; choose **Open**.
3. Agentshade lives in the menu bar, not the Dock. Click its icon there for the menu and Settings.

Or install it with Homebrew: `brew install --cask coachsteff/tap/agentshade`. Update it later with `brew upgrade --cask agentshade`.

To build it yourself from source instead, see [Install](#install).

> **An educational example, not a project to contribute to.** This macOS version of Agentshade is published so you can read it, copy it and adapt it under the GPL, without the CoachSteff brand ([TRADEMARKS.md](TRADEMARKS.md)). [Report a bug](https://github.com/CoachSteff/feedback/issues/new?template=bug-report-agentshade.yml) or [suggest an idea](https://github.com/CoachSteff/feedback/issues/new?template=idea-agentshade.yml) in the feedback channel; this repository takes no code contributions or pull requests, see [CONTRIBUTING.md](CONTRIBUTING.md). Only the macOS version is open source: the coming Windows version is a separate app and will not be.

Agentshade is an idle screen for your Mac that shows your AI agents at work. Step away from your Mac while they are busy and it covers every display with a slowly turning, glowing map of everything that is running: a dense star cluster at the centre, a ring of models around it, a ring of harnesses around that, and an outer ring of live sessions, each saying what it is doing right now. Light flows from every session through its harness and model into the core.

It knows by itself when Claude Code, Codex, Craft Agents, Antigravity, Cursor, opencode, Mistral Vibe, Aider and others are at work, so there is nothing to start or stop.

![Agentshade in the Deep Space theme](docs/images/space.jpg)

| Elder Lore, with runes | Neon Grid |
|---|---|
| ![Elder Lore theme with runic lettering](docs/images/lore.jpg) | ![Neon Grid theme](docs/images/grid.jpg) |
| **Living Forest** | **Deep Ocean** |
| ![Living Forest theme](docs/images/forest.jpg) | ![Deep Ocean theme](docs/images/ocean.jpg) |
| **Northern Lights** | **Christmas Eve** |
| ![Northern Lights theme](docs/images/aurora.jpg) | ![Christmas Eve theme](docs/images/christmas.jpg) |
| **Exploring: one harness selected** | |
| ![The overlay with Craft Agents selected and its detail panel open](docs/images/explore.jpg) | |

The screenshots use sample agents and a made-up notes vault.

## What it does

- **Knows when agents work.** It reads the transcripts each harness writes while it works. A transcript that is still growing, and whose turn has not ended, is an agent at work. The same files say which model it uses, which project it is in and which tool it is running. No hooks, no plug-ins, no permissions.
- **Shows the whole picture.** Five model families (Claude, ChatGPT, Gemini, Mistral, local models), the harnesses that drive them, and every session from the last ten minutes. Finished sessions fade from the outer ring; a harness can connect to several models, as Craft Agents often does.
- **Lets you explore.** Hover and click a session, harness, model, the core or a constellation: its chain lights up and a panel shows the details, which you can select and copy, with buttons to open the app, the project folder or the transcript. A session's panel also counts its tokens: the total, a small chart of how it grew, and the split into input, output, cache read and cache write. That works for Claude Code, Codex and whatever else writes Claude Agent SDK transcripts (Yab, and Craft Agents sessions that run on Claude); other sessions say *No token data*.
- **Draws your notes as the night sky.** Every note in a Markdown vault, such as an Obsidian vault, is a star. Each folder is a constellation whose lines are the real links between its notes; the biggest folder becomes a Milky Way from oldest to newest. Notes written in the last quarter hour flare up, so you can watch memory being written while agents work.
- **Seven themes.** Deep Space, Elder Lore, Living Forest, Neon Grid, Deep Ocean, Northern Lights and Christmas Eve, each with its own colours, background light, particles, path style and lettering.
- **Hides names in plain sight.** Write project, harness and model names in Braille, Runes, Ogham or any font you install (Aurebesh, Tengwar, pIqaD and the like), so the screen keeps its look while passers-by cannot read your work.
- **Stays out of the way.** It never appears by itself during a call, while a video plays or a presentation runs, during calendar meetings or in quiet hours, and it can wait for longer runs only. It tells you with a notification when your agents finish.

It runs as a small menu bar app. While the overlay is up, key presses go nowhere, so nothing reaches your agents by accident.

## Requirements

- macOS 15 Sequoia or later, on Apple silicon
- Xcode command line tools to build it (`xcode-select --install`)

## Install

To build from source:

```bash
git clone https://github.com/CoachSteff/agentshade.git
```

```bash
cd agentshade && ./build.sh install
```

`build.sh` compiles the app into `build/Agentshade.app`. With `install` it also copies it to `~/Applications` and starts it. There are no dependencies to download.

To start it with your Mac, open Settings › General and turn on **Open at login**.

## Using it

The brain in the menu bar fills in while agents work. Its menu lists the sessions at work, says when something is keeping the overlay away, and has:

- **Show Overlay Now**, also **⌃⌥⌘A** from anywhere, or the keys you chose (see *Shortcut* below). The default follows your keyboard layout: on AZERTY it is the key labelled A.
- **Show When I Step Away**
- **Pause for 1 Hour**
- **Demo Agents**: a handful of made-up sessions to show it off
- **Settings…** (⌘,)

If you use a menu bar manager such as Ice, Bartender or Thaw, the icon may start in its hidden section; drag it out once and it stays. Opening Agentshade again from Applications always brings up Settings.

On the overlay, hover and click to explore, or use the keyboard: **Tab**/**Shift-Tab** or the arrow keys move between targets, **Return** or **Space** opens the panel (VoiceOver reads each target), **Esc** closes the panel first. **Esc**, the **Return to work** button or the shortcut (**⌃⌥⌘A** unless you chose other keys in Settings › Overlay) takes you back.

### Settings

The live preview at the top shows every change as you make it, with your real agents or sample ones.

**Overlay**
- *When it appears*: after you have been away for a while (2 minutes by default), and optionally as soon as an agent starts. *Only for work that runs at least* keeps a quick question from bringing it up. *Once I dismiss it, stay away until the agents finish* is there for when you want to watch.
- *When the agents finish*: keep showing, marked done with the time, or fade out.
- *Screens and coming back*: every display or only the main one; explore with mouse and keyboard, or return at the first touch; and which corner holds the *Return to work* button while you explore (top right by default).
- *Shortcut*: the keys that show and hide the overlay from any app, **⌃⌥⌘A** by default. Click the field and press the keys you want, with at least one of ⌘, ⌃ or ⌥; the new shortcut works at once and the menu shows it. Esc cancels, Delete or the clear button removes it, and then only the menu opens the overlay. When macOS keeps those keys for itself (⌘Q, ⌘Tab, ⌘Space, ⌃Space, the screenshot keys ⌘⇧3, 4 and 5 and the like, or any shortcut turned on in System Settings › Keyboard › Keyboard Shortcuts), or macOS refuses to register them, Settings says so and the previous shortcut stays. macOS does not tell apps about most other apps' shortcuts. It reports only an app that claimed the keys for itself alone, and then Settings says *Another app already uses* them; any other clash shows only as both apps reacting, or the overlay not responding. Choose other keys then.

**Quiet Times**
- Never appear by itself while you are on a call (microphone or camera in use), while an app plays video or presents (apps keeping the display awake, apart from agent apps and background tools), during calendar meetings (asks for calendar access once), or between set hours. *Right now* says what is keeping it away.

**Notifications**
- A notification for each session as it stops, or one when all are done, with an optional chime, optionally only when you are away. A session that ends its turn is *done*; one that falls silent *may be waiting for you*. Runs under 15 seconds are never announced.

**Look**
- *Theme*: seven worlds, each shown as a preview.
- *Night sky*: notes from a vault, or decorative stars. Only folder names are shown, never note titles.
- *Backdrop*: deep space or frosted glass, with *Darkness*.
- *Feel*: rotation, glow, particles and film grain.
- *Details*: names on the rings, what each session is doing, clock and date, the legend, the text style (Readable, Braille, Runes, Ogham or an installed font) and the frame rate.

**Agents**
- Turn harnesses on or off. Cursor, opencode, Mistral Vibe and Aider are listed once they have run on your Mac; *Check for Harnesses* looks again without a restart and leaves your choices as they are.
- Add a harness of your own: *Add Harness…* takes a name, a symbol, the folder it writes its transcripts in and their format (Claude Code, Codex, Mistral Vibe or opencode). It is added only when the folder really holds transcripts in that format, and gets its own place on the harness ring. You can edit, turn off or remove it.
- See every session from the last ten minutes, and set how long a quiet agent still counts as working (long builds can keep an agent silent mid-turn).

**General**
- Open at login, menu bar icon, reset.

### Where it looks

| Harness | Transcripts |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| Craft Agents | `~/.craft-agent/workspaces/*/sessions` |
| Antigravity | `~/.gemini/antigravity/brain/*/.system_generated/logs` |
| Gemini CLI | `~/.gemini/tmp` |
| Yab, other Claude Agent SDK apps | `~/.claude/projects` |
| Cursor | `~/.cursor/chats` (the `cursor-agent` command), `~/.cursor/projects/*/agent-transcripts` (the app) |
| opencode | `~/.local/share/opencode/opencode.db` (version 1.2 or later) |
| Mistral Vibe | `~/.vibe/logs/session/unified` |
| Aider | `.aider.chat.history.md` in each project |
| Your own | The folder you choose, in a format above that Agentshade can read from any folder |

A harness of your own never shows a session twice. When its folder overlaps a built-in one, its sessions in that folder carry your harness's name instead (Craft Agents and Yab keep theirs), and turning it off hides them.

Gemini CLI rewrites one whole file per chat, which only shows *that* it is busy, not the model or the tool.

Aider keeps no central list of its sessions, so Agentshade looks in the folders running Aiders work in (from the list of your own processes) and in those where another harness has worked. It skips projects in Desktop, Documents, Downloads, Library and on other disks, because macOS would ask you for permission.

Cursor's command and opencode keep their sessions in a database. Agentshade reads a temporary copy, so it never locks theirs, and deletes the copy at once.

The night sky reads `~/Developer/LeftBrain` when it exists; choose any other folder of Markdown notes under Look › Night sky.

## Privacy

Everything stays on your Mac. Agentshade only reads: transcripts (also in folders you add yourself), the folders running Aiders work in, your notes vault (names, dates and links, never shown as text), and, if you turn them on, your calendar and whether the microphone or camera is in use. None of that ever leaves your Mac.

Agentshade tells you when a newer release is out; it never downloads or installs anything. Once a day at most, only if you turn on *Check for updates automatically* (Settings › General; off by default), and whenever you choose *Check for Updates…* in the menu or *Check Now* in Settings › General, it sends one request: `GET https://api.github.com/repos/CoachSteff/agentshade/releases/latest`, with the header `User-Agent: Agentshade/<version>` because GitHub refuses API requests without one. Nothing else is sent: no cookies, no account, no settings, no transcripts, vault or calendar data. From the answer it reads only the release number (`tag_name`) and the release page (`html_url`). When the release is newer than the one you run, the menu shows *Update to x.y.z available…* and Settings › About shows the same line with a *View Release* button; both open the release page, where you download it yourself. When you are offline or GitHub answers with an error, nothing changes. The time of the last check is kept in the app's user defaults (`updateLastCheck`), so a restart does not ask again. Turn the option off and Agentshade only asks when you choose one of those two. That request is the app's only network use.

## Command line

The app binary doubles as a test tool:

```bash
build/Agentshade.app/Contents/MacOS/Agentshade --scan
```

```bash
build/Agentshade.app/Contents/MacOS/Agentshade --render out.png --size 2560x1600 --theme lore --text runes
```

| Option | Effect |
|---|---|
| `--scan` | Prints the sessions it sees right now |
| `--quiet` | Says whether anything would keep the overlay away right now |
| `--hotkey` | Prints which physical key types A on this keyboard, the key the default shortcut uses |
| `--render out.png` | Draws one frame with sample agents; add `--live` for real ones, `--size WxH`, `--theme space\|lore\|forest\|grid\|ocean\|aurora\|christmas`, `--text readable\|braille\|runes\|ogham`, `--font "Family"`, `--vault /path` |
| `--render out.png --agents "agentshade,invoice-service" --done "agentshade"` | Draws only those sample agents (titles, comma-separated) and shows those after `--done` as finished; an unknown title, or either flag with `--live`, exits 2. The website's story ("From first agent to last") is four such frames: `--size 2400x1500 --theme space --text readable --vault <made-up vault>` with `--agents agentshade`, then adding `invoice-service` and `Draft newsletter`, then all three `--done`, resized to 2000 px WebP in `website/img/hero-1.webp` to `hero-4.webp` |
| `--render out.png --time 819564600 --phase 52.5 --layer base` | Render-only, for the website's live top picture. `--time` sets the scene clock in seconds since 1 January 2001 (the clock, timer and everything that breathes or pulses), `--phase` the map's rotation in degrees (40 is the usual still; it grows by 1 a second at the default speed), so `--time T+s --phase 40+s` is the overlay `s` seconds after `--time T --phase 40`. `--layer` draws only part of the scene: `base` (background colour, constellation lines and names, headline, hint, date, legend), `twinkle0` to `twinkle3` (the vault stars of one twinkle phase, full brightness, on black) or `icons` (the harness symbols, white, 64 pt each, in a strip). A bad number or layer exits 2. `website/shade.js` draws everything else itself and adds these, made with `--size 2400x1500 --theme space --text readable --vault <made-up vault> --time 819564600` (the vault: a folder `Notebook` under `/private/tmp` holding Journal, Ideas, Garden, Recipes and Reading with 80, 30, 22, 18 and 11 notes, some linking to each other, all written 1 to 21 hours before that time, so they shine a little brighter without flaring): `--layer base` as `img/shade-base.webp` (cwebp `-q 80`), `--layer twinkle0`…`3` as `img/shade-twinkle0.webp`…`3` and `--layer icons` as `img/shade-icons.webp` (both `-lossless`); `img/hero.jpg` is the whole scene at `--phase 40` (JPEG quality 78), the live picture's first frame. Compare a frame with `#shade-at=s` in the page's address against `--time 819564600+s --phase 40+s` |
| `--explore out.png --select harness:codex` | Draws the overlay with something selected and its panel open (`session:…`, `harness:…`, `model:claude`, `core`, `group:0`) |
| exit codes | `--render` and `--explore` exit 0 on success, 2 with a one-line message on bad arguments (`--size` takes 1 to 16384 per side), 1 when the file cannot be written |
| `--explore out.png --select core --focus model:claude` | Also draws the keyboard focus ring on that target (same ids as `--select`); an unknown id or no value exits with 2 |
| `--explore out.png --select none --return-corner bottom-left` | Puts the *Return to work* button in that corner (`top-left`, `top-right`, `bottom-left`, `bottom-right`; top right when left out, whatever your settings say); another value or none exits with 2. `--select none` draws the overlay with nothing selected and no panel |
| `--icon out.png` | Draws the app icon at 1024 px |
| `-snapshotSettings out.png -settingsPane look` | Saves a picture of the Settings window, sidebar included, with that pane selected (`overlay`, `quiet`, `notify`, `look`, `agents`, `general`, `about`), using demo agents, and quits. The window server takes the picture, as on screen; your own window needs no screen recording permission |
| `-snapshotAppearance dark` | With `-snapshotSettings`, draws that picture in dark (or `light`) for this run only; the system appearance and saved settings are left alone |
| `-snapshotScale 2` | With `-snapshotSettings`, a Retina picture at twice the pixel size, also from a non-Retina screen |
| `-simulatedLatestVersion 9.9.9` | Answers the update check with this release instead of asking GitHub: no network, nothing stored. With `-snapshotSettings` it is the only way an update notice appears in the picture |
| `-simulatedShortcutClash YES` | With `-snapshotSettings`, shows the warning for ⌃⌥⌘K held exclusively by another app, as if you had just pressed it; nothing is registered |
| `-simulatedHarness /tmp/otter` | With `-snapshotSettings`, lists a made-up harness of your own, Otter, on that folder instead of your real ones; nothing is saved |
| `-settingsSheet harness` | With `-snapshotSettings -settingsPane agents` (or `-openSettings YES`), opens the sheet that adds a harness, or edits the first of your own; the picture then shows the sheet |
| `-settingsScrollTo shortcut` | With `-snapshotSettings` (or `-openSettings YES`), scrolls the Overlay pane to its Shortcut card; any card title in lower case works too (`feel`, `night sky`), and `end` scrolls to the bottom of the pane |
| `-showOverlay YES` | Starts with the overlay up |

To check all fourteen Settings pictures, look at each one beside a `screencapture -l` of the same window: the sidebar drawn with the pane selected, labels and controls readable. Settings opens on your screen for a few seconds per picture, and your saved settings stay as they were:

```bash
mkdir -p /tmp/shots && defaults export io.github.coachsteff.agentshade /tmp/before.plist
for pane in overlay quiet notify look agents general about; do for look in light dark; do
  build/Agentshade.app/Contents/MacOS/Agentshade -snapshotSettings /tmp/shots/$pane-$look.png -settingsPane $pane -snapshotAppearance $look
done; done
defaults export io.github.coachsteff.agentshade /tmp/after.plist && cmp /tmp/before.plist /tmp/after.plist
```

## Building and changing it

The code is plain Swift and SwiftUI with no packages, built by `swiftc` from `build.sh`. The version number lives in `build.sh`. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the pieces fit together, and [CHANGELOG.md](CHANGELOG.md) for what changed.

Settings are stored in the user defaults domain `io.github.coachsteff.agentshade`.

### Release build

`./build.sh release` builds the same app, signs it with the Developer ID of CS Workx (BE) with the hardened runtime and a secure timestamp, has Apple notarize it, staples the ticket and leaves three files ready to attach to a GitHub release: `build/Agentshade.dmg` (the app and an Applications shortcut, itself signed, notarized and stapled), the same image as `build/Agentshade-<version>.dmg`, and `build/Agentshade-<version>.zip`. It stops at the first step that fails. Add `install` to install that copy too. The plain `./build.sh` signs ad hoc, needs no credentials and stays the way to build for yourself.

It needs two things in the keychain of the Mac that builds:

- the identity "Developer ID Application: CS Workx (BE) (D285U6J897)" (`security find-identity -v -p codesigning`);
- a notarytool profile named `cs-workx-notary`, made once from an App Store Connect API key: `xcrun notarytool store-credentials cs-workx-notary --key <AuthKey.p8> --key-id <key id> --issuer <issuer id>`.

`AGENTSHADE_SIGN_IDENTITY` and `AGENTSHADE_NOTARY_PROFILE` override both names. `Resources/Agentshade.entitlements` grants the hardened runtime access to the calendar, so the meeting check can ask for it; the microphone and camera checks only read whether a device is in use and need no entitlement. To check a result: `spctl --assess --type execute -vv build/Agentshade.app` says `source=Notarized Developer ID`, `spctl --assess --type open --context context:primary-signature -vv build/Agentshade.dmg` says the same, and `xcrun stapler validate` passes on both.

When publishing, attach `Agentshade.dmg` under exactly that name: the download link above and the website's, `releases/latest/download/Agentshade.dmg`, depend on it. The versioned `Agentshade-<version>.dmg` must be attached too: the Homebrew cask downloads it.

After publishing, run `tools/update-cask.sh`. It takes the version from `build.sh`, checksums that release's versioned DMG, and commits and pushes the new version and sha256 to the cask in the [CoachSteff/homebrew-tap](https://github.com/CoachSteff/homebrew-tap) repository (a local clone, by default `~/Developer/homebrew-tap`, or the folder in `AGENTSHADE_TAP_DIR`). `tools/update-cask.sh --check` only compares the cask on GitHub with the latest release and exits 1 on a mismatch.

### Website

`website/` is the static one-page site at [agentshade.coachsteff.live](https://agentshade.coachsteff.live): plain HTML and CSS, no build step and no third-party scripts or fonts. Its pictures come from the app itself (`--render` and `--explore` with sample agents and a made-up vault, `-snapshotSettings … -snapshotScale 2` in light and dark). After every release and every change in `website/`, `tools/deploy-website.sh` publishes it and checks that the live site matches `website/`, shows the version in `build.sh` and has the download link; `tools/deploy-website.sh --check` only checks.

The badges at the top of this README and the pills on the website come from one list in `tools/badges.swift`; the release pill takes its version from `build.sh`. After changing either, run `swift tools/badges.swift`. `./test.sh` fails while they are out of step.

### Tests

`./test.sh` compiles `Sources/*.swift` (except `main.swift`) together with `Tests/*.swift` into `build/AgentshadeTests` and runs it, using only `swiftc`. It exits non-zero when any check fails. Each `Tests/<Area>Tests.swift` holds one function that calls `check`, listed in `Tests/main.swift`. The transcript tests write small synthetic JSONL files into a temporary folder and point `TranscriptScanner(root:)` at it, so they never touch your home folder, user defaults or a notes vault.

## Licence

The macOS version of Agentshade, the code in this repository, is copyleft free software, released under the **GNU General Public License, version 3 or later**. You may use, study, share and change it, as long as anything you distribute stays under the same licence and keeps its source open. See [LICENSE](LICENSE). The coming Windows version is a separate app, not part of this repository, and will not be open source.

Model, harness and app names are used only to say what Agentshade recognises; they belong to their owners. The themes are original artwork inspired by genres, not by any particular film or game.

## Author

Made by Steff Vanhaverbeke, alongside [Dayshade](https://github.com/CoachSteff/dayshade). Website: [agentshade.coachsteff.live](https://agentshade.coachsteff.live).
