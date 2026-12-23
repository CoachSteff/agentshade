# Privacy

Everything Agentshade reads stays on your Mac. The only request it sends by itself is a check for a newer release, described [below](#the-update-check), and the automatic check is off by default.

## What it reads

- **Transcripts** that your agents write, also in folders you add yourself. [Where it looks](where-it-looks.md) lists them all.
- **The folders running Aiders work in**, from the list of your own processes.
- **Your notes folder**: names, dates and links. They are never shown as text; the night sky shows folder names only.
- **Whether the microphone or camera is in use**, to stay away during calls, only if you turn on *While I'm on a call* in Settings › Quiet Times. It is off by default, and it never listens or looks.
- **Which apps keep the display awake**, to stay away during a video or a presentation. This is on by default; turn it off under Settings › Quiet Times.
- **Your calendar**, only if you turn on *During calendar meetings*. macOS then asks for your permission.

Agentshade only reads these things, and none of them ever leaves your Mac.

## The update check

Agentshade tells you when a newer release is out. It never downloads or installs anything.

**When it asks**

- At most once a day, and only if you turn on *Check for updates automatically* in Settings › General. It is off by default.
- Whenever you choose *Check for Updates…* in the menu, or *Check Now* in Settings › General.

**What it sends**

One request:

```
GET https://api.github.com/repos/CoachSteff/agentshade/releases/latest
User-Agent: Agentshade/<version>
```

The `User-Agent` header is there because GitHub refuses API requests without one. Nothing else is sent: no cookies, no account details, no settings, and no transcript, notes or calendar data.

**What it does with the answer**

It reads only the release number (`tag_name`) and the address of the release page (`html_url`). When that release is newer than yours, the menu shows *Update to x.y.z available…*, and Settings › About shows the same line with a *View Release* button. Both open the release page, where you download it yourself.

When you are offline or GitHub answers with an error, nothing changes.

**What it keeps**

The time of the last check, in the app's user defaults (`updateLastCheck`), so a restart does not ask again.

## Links and feedback

Links in the app open in your browser. *Send Feedback…* opens a form on GitHub there, with your Agentshade and macOS versions filled in.
