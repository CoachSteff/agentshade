# Agentshade

Agentshade is a screen shade for macOS that appears while your AI agents work. When you step away, it covers every display with a slowly turning, glowing map of what is running: a brain at the centre, then a ring of models (Claude, ChatGPT, Gemini, Mistral, local), a ring of harnesses (Claude Code, Codex, Craft Agents, Antigravity and more) and an outer ring of live sessions, each with what it is doing right now. Light pulses flow from every session through its harness and model into the brain.

Move the mouse or press a key and it fades away. Key presses on the overlay go nowhere, so nothing reaches your agents by accident.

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

The brain in the menu bar fills in while agents work. Its menu lists them, and has **Show Overlay Now** (also ⌃⌥⌘A from anywhere), **Show When I Step Away** and **Demo Agents**.

Settings, with a live preview on top:

- **Overlay**: show after you have been away for a while (20 s by default), or as soon as an agent starts; what happens when the agents finish; every display or just the main one.
- **Look**: deep space or frosted glass, rotation, glow, particles, film grain, labels, clock, frame rate.
- **Agents**: which harnesses to watch, every session seen in the last ten minutes, and how long a silent agent still counts as working.
- **General**: open at login, menu bar icon.

## Command line

```bash
build/Agentshade.app/Contents/MacOS/Agentshade --scan
build/Agentshade.app/Contents/MacOS/Agentshade --render out.png --size 2560x1600 [--live]
build/Agentshade.app/Contents/MacOS/Agentshade -snapshotSettings out.png -settingsPane agents
build/Agentshade.app/Contents/MacOS/Agentshade --icon Resources/icon-1024.png
```

`--scan` prints the sessions it sees. `--render` draws one frame with sample agents (or the real ones with `--live`).

## Licence

GNU General Public License, version 3 or later. Made by Steff Vanhaverbeke.
