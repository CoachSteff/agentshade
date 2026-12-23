# Settings

Choose **Settings…** (⌘,) in the menu, or open Agentshade again from Applications. The live preview at the top shows every change as you make it, with your real agents or sample ones.

- [The menu](#the-menu)
- [On the overlay](#on-the-overlay)
- [Overlay](#overlay)
- [Quiet Times](#quiet-times)
- [Notifications](#notifications)
- [Look](#look)
- [Agents](#agents)
- [General](#general)

## The menu

The brain in the menu bar fills in while agents work. Its menu lists the sessions at work and says when something is keeping the overlay away. It also has:

- **Show Overlay Now**, the same as the [shortcut](#shortcut).
- **Show When I Step Away**.
- **Pause for 1 Hour**.
- **Demo Agents**: a handful of made-up sessions to show it off.
- **Check for Updates…**: see [Privacy](privacy.md#the-update-check).
- **Send Feedback…**: opens a bug report form in your browser.
- **About Agentshade**, **Settings…** and **Quit Agentshade**.

If you use a menu bar manager such as Ice, Bartender or Thaw, the icon may start in its hidden section. Drag it out once and it stays.

## On the overlay

Hover and click a session, a harness, a model, the core or a constellation. Its chain lights up and a panel shows the details, which you can select and copy. Buttons in the panel open the app, the project folder or the transcript.

With the keyboard:

- **Tab**, **Shift-Tab** and the arrow keys move between targets. VoiceOver reads each one.
- **Return** or **Space** opens the panel.
- **Esc** closes the panel. With no panel open, it takes you back to work.

Other keys do nothing, so nothing reaches your agents by accident.

**Tokens.** A session's panel counts its tokens: the total, a small chart of how it grew, and the split into input, output, cache read and cache write. This works for Claude Code, Codex and whatever else writes Claude Agent SDK transcripts (Yab, and Craft Agents sessions that run on Claude). Other sessions say *No token data*.

**What the map shows.** There are five model families: Claude, ChatGPT, Gemini, Mistral and local models. A harness can connect to several of them, as Craft Agents often does. The outer ring holds every session from the last ten minutes, and finished ones fade from it.

## Overlay

### When it appears

- *When I step away while agents work*: after 2 minutes away by default.
- *As soon as an agent starts*: also show it then.
- *Only for work that runs at least*: keeps a quick question from bringing it up.
- *Once I dismiss it, stay away until the agents finish*: for when you want to watch them work.

### Shortcut

These keys show and hide the overlay from any app. The default is **⌃⌥⌘A**. It follows your keyboard layout: on AZERTY it is the key labelled A.

To change it, click the field and press the keys you want, with at least one of ⌘, ⌃ or ⌥. The new shortcut works at once and the menu shows it. **Esc** cancels. **Delete** or the clear button removes the shortcut, and then only the menu opens the overlay.

**Keys macOS keeps for itself.** Some shortcuts cannot be used: ⌘Q, ⌘Tab, ⌘Space, ⌃Space, the screenshot keys ⌘⇧3, 4 and 5 and the like, and any shortcut turned on in System Settings › Keyboard › Keyboard Shortcuts. When you try one of these, or macOS refuses to register your keys, Settings says so and the previous shortcut stays.

**Keys another app uses.** macOS does not tell apps about most other apps' shortcuts. It reports only an app that claimed the keys for itself alone, and then Settings says *Another app already uses* them. Any other clash shows only as both apps reacting, or the overlay not responding. Choose other keys then. The measurements behind this are in [Shortcut clashes](shortcut-clash.md).

### When the agents finish

Keep showing the overlay, marked done with the time, or let it fade out.

### Screens and coming back

- Cover every display, or only the main one.
- Explore with mouse and keyboard, or return at the first touch.
- Choose the corner for the *Return to work* button while you explore: top right by default.

## Quiet Times

The overlay never appears by itself:

- while you are on a call (microphone or camera in use), if you turn it on: it is off by default;
- while an app plays video or presents, which means an app that keeps the display awake, apart from agent apps and background tools;
- during calendar meetings, which asks for calendar access once;
- between set hours.

*Right now* says what is keeping it away. The shortcut and the menu still show the overlay when you ask.

## Notifications

Get a notification for each session as it stops, or one when all are done. A chime is optional, and so is being told only when you are away.

A session that ends its turn is *done*. One that falls silent *may be waiting for you*. Runs under 15 seconds are never announced.

## Look

- *Theme*: Deep Space, Elder Lore, Living Forest, Neon Grid, Deep Ocean, Northern Lights or Christmas Eve. Each has its own colours, background light, particles, path style and lettering, and is shown as a preview.
- *Night sky*: notes from a folder, or decorative stars. See [below](#the-night-sky).
- *Backdrop*: deep space or frosted glass, with *Darkness*.
- *Feel*: rotation, glow, particles and film grain.
- *Details*: names on the rings, what each session is doing, clock and date, the legend, the text style and the frame rate.

### Text style

Project, harness and model names can be written as Readable, Braille, Runes, Ogham or any font you install (Aurebesh, Tengwar, pIqaD and the like). The screen keeps its look while passers-by cannot read your work.

### The night sky

Every note in a folder of Markdown files, such as an Obsidian vault, is a star. Each folder is a constellation, and its lines are the real links between its notes. The biggest folder becomes a Milky Way from oldest to newest.

Notes written in the last quarter hour flare up, so you can watch memory being written while agents work. Only folder names are shown, never note titles.

## Agents

- **Harnesses.** Turn each one on or off. Cursor, opencode, Mistral Vibe and Aider are listed once they have run on your Mac. *Check for Harnesses* looks again without a restart and leaves your choices as they are.
- **Your own harnesses.** *Add Harness…* takes a name, a symbol, the folder it writes its transcripts in, and their format (Claude Code, Codex, Mistral Vibe or opencode). It is added only when the folder really holds transcripts in that format, and gets its own place on the harness ring. You can edit it, turn it off or remove it. Is your agent app missing from the list? [Share a harness recipe](https://github.com/CoachSteff/feedback/issues/new?template=harness-agentshade.yml), so it can be built in.
- **Sessions now.** Every session from the last ten minutes.
- **Detection.** How long a quiet agent still counts as working. Long builds can keep an agent silent in the middle of a turn.

[Where it looks](where-it-looks.md) lists the files behind each harness.

## General

- *Open at login*.
- *Show icon in the menu bar*.
- *Check for updates automatically* and *Check Now*: see [Privacy](privacy.md#the-update-check).
- Reset all settings.

Settings are stored in the user defaults domain `io.github.coachsteff.agentshade`.
