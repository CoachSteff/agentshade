<p align="center">
  <img src="Resources/icon-1024.png" alt="Agentshade icon" width="128">
</p>

<h1 align="center">Agentshade</h1>

<p align="center">
  An idle screen for your Mac that shows your AI agents at work.
</p>

<p align="center">
  <!-- badges:start -->
  <a href="https://github.com/CoachSteff/agentshade/releases"><img alt="Release" src="https://img.shields.io/github/v/release/CoachSteff/agentshade?label=release"></a>
  <a href="LICENSE"><img alt="Code licence: GPL-3.0-or-later" src="https://img.shields.io/badge/code-GPL--3.0--or--later-blue"></a>
  <a href="TRADEMARKS.md"><img alt="Brand: all rights reserved" src="https://img.shields.io/badge/brand-all%20rights%20reserved-393939"></a>
  <a href="https://github.com/CoachSteff/feedback"><img alt="Feedback: bugs and ideas welcome" src="https://img.shields.io/badge/feedback-bugs%20and%20ideas%20welcome-393939"></a>
  <a href="CONTRIBUTING.md"><img alt="Authorship: single author" src="https://img.shields.io/badge/authorship-single%20author-393939"></a>
  <br>
  <img alt="macOS 15+" src="https://img.shields.io/badge/macOS-15%2B-000000?logo=apple&logoColor=white">
  <img alt="Swift and SwiftUI" src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white">
  <a href="CHANGELOG.md"><img alt="Keep a Changelog" src="https://img.shields.io/badge/changelog-keep%20a%20changelog-393939"></a>
  <!-- badges:end -->
</p>

<p align="center">
  <img src="docs/images/agentshade-demo.gif" alt="Agentshade in ten seconds: AI agents start working, you step away and the shade appears, a click on an agent shows what it is doing, and every agent is marked done" width="720">
</p>

<p align="center">
  <a href="https://agentshade.coachsteff.live/#demo">Watch the demo video</a> ·
  <a href="https://agentshade.coachsteff.live">Website</a> ·
  <a href="#install">Install</a> ·
  <a href="docs/README.md">Documentation</a>
</p>

## What it does

Step away while your agents are busy, and Agentshade covers your displays with a slowly turning map of everything that is running. Models circle a glowing core, the apps that drive them (*harnesses*) circle the models, and the outer ring holds the live sessions, each saying what it is doing right now.

- **Knows when agents work.** On its own it recognises Claude Code, Codex, Craft Agents, Antigravity, Gemini CLI, Cursor, opencode, Mistral Vibe, Aider and Yab, and you can add a harness of your own. No hooks or plug-ins.
- **Lets you explore.** Click anything on the map to see its details, such as the project, the current tool and, for many sessions, the tokens used.
- **Draws your notes as the night sky.** Every note in a Markdown folder, such as an Obsidian vault, becomes a star, and every folder a constellation.
- **Keeps your work unreadable to passers-by, if you like.** Names can appear in Braille, runes, Ogham or a font you installed.
- **Stays out of the way.** It does not appear by itself during a video or a presentation, nor during a call if you turn that on, and a notification tells you when your agents finish.

![Agentshade in the Deep Space theme](docs/images/space.jpg)

There are seven themes. These are the other six:

| Elder Lore, with runes | Neon Grid |
|---|---|
| ![Elder Lore theme with runic lettering](docs/images/lore.jpg) | ![Neon Grid theme](docs/images/grid.jpg) |
| **Living Forest** | **Deep Ocean** |
| ![Living Forest theme](docs/images/forest.jpg) | ![Deep Ocean theme](docs/images/ocean.jpg) |
| **Northern Lights** | **Christmas Eve** |
| ![Northern Lights theme](docs/images/aurora.jpg) | ![Christmas Eve theme](docs/images/christmas.jpg) |

The pictures use sample agents and a made-up notes folder.

## Minimum requirements

- macOS 15 Sequoia or later.
- A Mac with Apple silicon. Intel Macs are not supported.
- About 3.4 MB of disk space.
- At least one supported AI agent app, such as Claude Code, Codex or Cursor ([the full list](docs/where-it-looks.md)).
- Permissions: notifications, asked at first launch (you can say no), and your calendar, only if you turn on calendar meetings. Nothing else: no screen recording, accessibility, microphone or camera access.
- No internet connection, except for the update check, which runs only if you turn it on or choose Check for Updates.

## Install

**[Download Agentshade](https://github.com/CoachSteff/agentshade/releases/latest/download/Agentshade.dmg)**, signed and notarized by Apple. Open the disk image, drag Agentshade onto the Applications shortcut, and open it from there. macOS asks once whether you want to open an app from the internet: choose **Open**.

Or use Homebrew:

```bash
brew install --cask coachsteff/tap/agentshade
```

Update it later with `brew upgrade --cask agentshade`. To build the app from source, see [Building](docs/building.md).

## Using it

Agentshade lives in the menu bar, as a brain that fills in while agents work. Its menu lists the sessions at work and holds the main actions: show the overlay now, show it when you step away, pause for an hour, try it with demo agents, and open Settings.

By default the overlay comes up once you have been away for two minutes while agents work. The basics:

| To | Do this |
|---|---|
| Show or hide the overlay | Press **⌃⌥⌘A** in any app |
| Explore the map | Hover and click, or use **Tab**, the arrow keys and **Return** |
| Go back to work | Press **Esc**, or click **Return to work** |

While the overlay is up, your typing does not reach the apps behind it.

![The overlay with Craft Agents selected and its detail panel open](docs/images/explore.jpg)

If you cannot find the icon, a menu bar manager may have hidden it. Opening Agentshade again from Applications always brings up Settings.

### Settings

A live preview shows each change as you make it.

- **Overlay**: when it appears, what happens when the agents finish, which displays it covers, and the shortcut.
- **Quiet Times**: when it must never appear by itself, including calendar meetings and set hours.
- **Notifications**: one per session or one when all are done, with or without a chime.
- **Look**: theme, night sky, backdrop, motion, lettering and frame rate.
- **Agents**: which harnesses to show, and your own.
- **General**: open at login, the menu bar icon and update checks.

[Every setting explained](docs/settings.md)

## Privacy

- Your transcripts, notes and calendar never leave your Mac. Agentshade only reads them.
- The night sky shows folder names, never the titles or text of your notes.
- It checks whether the microphone or camera is in use only if you turn that on, and never what they pick up.
- It reads your calendar only if you turn that on.
- The only request it sends by itself asks GitHub for the latest release number. The daily check is off until you turn it on, and nothing is ever downloaded or installed for you.

[Privacy in full](docs/privacy.md)

## Documentation

- [Questions and answers](docs/faq.md): taking part, CPU and battery, the network and what it reads
- [Settings](docs/settings.md): every option, pane by pane
- [Where it looks](docs/where-it-looks.md): the files it reads for each harness
- [Privacy](docs/privacy.md): what is read, and the one request it sends by itself
- [Command line](docs/command-line.md): test aids and picture rendering
- [Building](docs/building.md): build, test and release
- [Architecture](docs/ARCHITECTURE.md): how the code fits together
- [Changelog](CHANGELOG.md): what changed in each version

## Take part

[Report a bug](https://github.com/CoachSteff/feedback/issues/new?template=bug-report-agentshade.yml), [suggest an idea](https://github.com/CoachSteff/feedback/issues/new?template=idea-agentshade.yml) or [share a harness recipe](https://github.com/CoachSteff/feedback/issues/new?template=harness-agentshade.yml). Agentshade is open source with a single author: the code is here to read, copy and adapt, and pull requests are not merged ([how to take part](CONTRIBUTING.md)).

## Licence

The code in this repository is licensed under [GPL-3.0-or-later](LICENSE). The CoachSteff name and logo are not included ([brand notes](TRADEMARKS.md)).

## Author

Made by Steff Vanhaverbeke, [CoachSteff.live](https://coachsteff.live), who also makes [Dayshade](https://github.com/CoachSteff/dayshade).
