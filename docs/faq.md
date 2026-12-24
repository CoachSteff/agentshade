# Questions and answers

## How can you take part?

Report a bug, suggest an idea or share a harness recipe in the [feedback channel](https://github.com/CoachSteff/feedback). What ships is credited in the changelog. Agentshade has a single author, so pull requests are not merged. You may fork the code and adapt it under its licence, without the CoachSteff brand. The details are in [CONTRIBUTING.md](../CONTRIBUTING.md).

## What does it cost in CPU and battery?

With the shade down and no agent at work, it uses under 1% of one CPU core. With the shade up, it draws a moving scene at 30 frames per second, and that takes about 40% of one core. Both figures come from version 1.9.3 on a base M4 Mac mini with one display.

How this was measured:

- The 1.9.3 release, installed from the public download, on a base M4 Mac mini with one display (5K, shown at 2560×1440, 30 Hz), nobody at the Mac.
- Default settings at 30 frames per second, with a made-up home folder and three sample sessions.
- The CPU time of the Agentshade process over two minutes, after a 40-second warm-up. Four runs with the shade down (0.7 to 0.8%) and six with it up (41.8 to 42.4%), three of them with the screen locked.

Up to version 1.9.2 the app used more and more CPU the longer the shade stayed up. Version 1.9.3 fixed that. The details are in the [performance report of 23 December 2026](performance-2026-12-23.md).

The extra work for the macOS window server was not measured.

Battery life has not been measured, so there is no figure for it. The shade only draws while it is up, and it closes when your displays sleep. It draws at 30 frames per second unless you choose 60 under [Settings › Look](settings.md). The preview in Settings stops drawing when you can't see it.

## What does it send over the network?

Agentshade has no telemetry, analytics or crash reporting. The only request the app sends by itself is a check for a newer release. The automatic check is off by default.

**The update check.** If you turn the automatic check on, the app checks at most once a day. It also checks whenever you choose *Check for Updates* or *Check Now*. Each check is one request to GitHub for the latest release, with the app's name and version in the `User-Agent` header. As with any web request, GitHub sees your IP address. Nothing is downloaded or installed for you.

**Links you click** open in your browser: *View Release*, *Send Feedback* and the links under Settings › About. The feedback link fills in your Agentshade and macOS versions.

Some buttons open something on your Mac instead, such as Finder, Obsidian or System Settings. Notifications are made on your Mac.

## What does it read on your Mac?

- **Transcripts** your agents write, to see who is at work, with which model, project and tool, and how many tokens a session used. The shade shows session titles, and some come from the first line of what you asked. So someone looking at your screen can read them. [Where it looks](where-it-looks.md) lists every folder.
- **Your notes folder**. Agentshade opens the notes to find the links between them, and uses names and dates to place the stars. The night sky shows folder names, never note titles or text.
- **How long since your last key press or mouse move**, to know that you are away.
- **Which apps keep the display awake**, so the shade stays away during a video or a presentation. This is on by default and you can turn it off.
- **The list of your own processes**, to find the folders where Aider is running.
- **Only if you turn them on**: your calendar, and whether the microphone or camera is in use. Agentshade never listens or looks.

Agentshade reads these things and leaves them as they are. None of them leaves your Mac. For Cursor's command and opencode it reads a temporary copy of their database and deletes that copy at once.

## How was it built?

Steff built it with AI coding agents, working from a written [backlog](../BACKLOG.md). The full story is under [How it was built](https://agentshade.coachsteff.live/#how-it-was-built) on the website.

## Where can you read more about privacy?

[Privacy](privacy.md) lists what Agentshade reads and what it sends. [How Agentshade works](ARCHITECTURE.md) explains how the code does it.
