# Agentshade

Agentshade is a screen shade for macOS that appears while your AI agents work. When you step away, it covers every display with a slowly turning, glowing map of what is running: a brain at the centre, then a ring of models (Claude, ChatGPT, Gemini, Mistral, local), a ring of harnesses (Claude Code, Codex, Craft Agents, Antigravity and more) and an outer ring of live sessions, each with what it is doing right now. Light pulses flow from every session through its harness and model into the brain.

By default you can explore it: hover and click a session, harness, model, the core or a constellation, and its whole chain lights up while a panel shows the details, which you can select and copy, with buttons to open the app, the project folder or the transcript. Esc, the Return button or ⌃⌥⌘A takes you back. Key presses on the overlay go nowhere, so nothing reaches your agents by accident. If you prefer it to vanish at the first touch of mouse or keyboard, choose that under Overlay.

The shortcut follows your keyboard layout: on AZERTY it is the key labelled A, not the one where QWERTY has it.

## The night sky

Behind the rings, every note in your Markdown vault is a star (LeftBrain at `~/Developer/LeftBrain` by default, or any Obsidian vault). Each folder is a constellation whose lines are the real links between its notes. The biggest folder, a log, becomes a Milky Way running from oldest at the lower left to newest at the upper right. Notes written in the last quarter hour flare up, so you can watch memory being written while agents work. Only folder names appear, never note titles. A legend in the lower left explains every shape.

## How it knows agents are working

Every harness writes a transcript while it works. Agentshade checks them every two seconds: a transcript that is still growing, and whose turn has not ended, is an agent at work. It reads the model, the project and the current tool from the same files. No hooks, no plug-ins, no permissions.

| Harness | Where it looks |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| Craft Agents | `~/.craft-agent/workspaces/*/sessions` |
| Antigravity | `~/.gemini/antigravity/conversations` |
| Gemini CLI | `~/.gemini/tmp` |
| Yab, other Agent SDK apps | `~/.claude/projects` |

## Install

```bash
./build.sh install
```

Builds `build/Agentshade.app` with `swiftc` (no Xcode project, no packages), copies it to `~/Applications` and starts it. Requires macOS 15 on Apple silicon.

## Using it

The brain in the menu bar fills in while agents work. Its menu lists them, and has **Show Overlay Now** (also ⌃⌥⌘A from anywhere), **Show When I Step Away**, **Pause for 1 Hour** and **Demo Agents**.

Settings, with a live preview on top:

- **Overlay**: show after you have been away for a while (2 minutes by default), or as soon as an agent starts; optionally only for work that runs longer than a minimum, and optionally stay away after you dismiss it until the agents finish; what happens when the agents finish; every display or just the main one.
- **Quiet Times**: never appear by itself during a call (microphone or camera in use), while an app plays video or presents, during calendar meetings, or between set hours. A live line says what is keeping it away right now.
- **Notifications**: a macOS notification and chime when each session stops, or once when all are done; optionally only when you are away. A session that ends its turn is done; one that falls silent may be waiting for you.
- **Look**: six themes (Deep Space, Elder Lore, Living Forest, Neon Grid, Deep Ocean, Northern Lights), each with its own colours, background light, particles, path style and lettering; names and status in Braille, Runes (Elder Futhark), Ogham, or any installed font such as Aurebesh, Tengwar Annatar or pIqaD, night sky from your vault or decorative stars, deep space or frosted glass, rotation, glow, particles, film grain, labels, clock, frame rate.
- **Agents**: which harnesses to watch, every session seen in the last ten minutes, and how long a silent agent still counts as working.
- **General**: open at login, menu bar icon.

## Command line

```bash
build/Agentshade.app/Contents/MacOS/Agentshade --scan
build/Agentshade.app/Contents/MacOS/Agentshade --quiet
build/Agentshade.app/Contents/MacOS/Agentshade --hotkey
build/Agentshade.app/Contents/MacOS/Agentshade --explore out.png harness:craftAgents
build/Agentshade.app/Contents/MacOS/Agentshade --render out.png --size 2560x1600 [--live]
build/Agentshade.app/Contents/MacOS/Agentshade -snapshotSettings out.png -settingsPane agents
build/Agentshade.app/Contents/MacOS/Agentshade --icon Resources/icon-1024.png
```

`--scan` prints the sessions it sees, `--quiet` whether anything would keep the overlay away right now. `--render` also takes `--theme lore|forest|grid|ocean|aurora`, `--text braille|runes|ogham` or `--font "Family Name"`. `--render` draws one frame with sample agents (or the real ones with `--live`).

## Licence

GNU General Public License, version 3 or later. Made by Steff Vanhaverbeke.
