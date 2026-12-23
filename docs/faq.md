# Questions and answers

## Why are contributions not accepted?

Agentshade is a working example, published so people can learn from it. Changes come only from Steff's own [backlog](../BACKLOG.md), so pull requests are closed without review. The [contribution policy](../CONTRIBUTING.md) says the same.

You may fork it, copy parts and adapt them under [GPL-3.0-or-later](../LICENSE). Leave out the CoachSteff name and signature ([brand notes](../TRADEMARKS.md)).

Bug reports and ideas are welcome: [report a bug](https://github.com/CoachSteff/feedback/issues/new?template=bug-report-agentshade.yml) or [suggest an idea](https://github.com/CoachSteff/feedback/issues/new?template=idea-agentshade.yml).

## What does it cost in CPU and battery?

With the shade down and no agent at work, it used about 0.4% of one CPU core in a measurement of version 1.9.2. With the shade up, it draws a moving scene at 30 frames per second, and that takes more. There is no figure for that yet: the only measurement so far was made while the Mac was busy with other work, and a figure from a quiet Mac will replace this line.

How this was measured:

- The 1.9.2 release build, on a Mac with an M2 Max chip and two displays (3440×1440 and 1920×1080).
- Default settings at 30 frames per second, with notifications and the keyboard shortcut turned off for the test copy.
- Three sample sessions and a small made-up notes folder of 161 notes.
- The CPU time of the Agentshade process over two minutes, after a 40-second warm-up.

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
