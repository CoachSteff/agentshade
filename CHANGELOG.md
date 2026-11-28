# Changelog

## 1.0.1 · 28 November 2026

- No more "All done" while an agent is still busy. A tool that is still running (a long build, tests, a download) now keeps the agent at work for up to 15 minutes of silence, Claude Code subagents count as work for their session, and Antigravity's brief pauses between steps no longer read as the end of a turn.
- Antigravity is seen again. Newer versions keep a readable step-by-step transcript per conversation, so Agentshade now shows its model, the conversation title and what it is doing, and knows when a turn has ended. Older conversation files are still recognised by their timestamp.

## 1.0.0 · 27 November 2026

The first release.

- Knows when agents work in Claude Code, Codex, Craft Agents, Antigravity, Gemini CLI, Yab and other Claude Agent SDK apps, by reading their transcripts. No hooks, plug-ins or permissions.
- A full-screen overlay with a star-cluster core inside rings of models, harnesses and sessions, light paths with flowing pulses, a turning dial and a legend.
- Explore it: hover and click any part to light up its chain and open a panel with selectable details and buttons to open the app, the project folder or the transcript. Esc, the Return button or ⌃⌥⌘A takes you back.
- Your notes vault as the night sky: folders become constellations linked by your real links, the biggest folder a Milky Way, fresh notes flare up.
- Six themes: Deep Space, Elder Lore, Living Forest, Neon Grid, Deep Ocean and Northern Lights.
- Text styles that hide names in plain sight: Braille, Runes, Ogham or any installed font.
- Appears when you step away (after 2 minutes by default) or when an agent starts, optionally only for longer runs; Pause for 1 Hour in the menu.
- Quiet times: never by itself during calls, videos and presentations, calendar meetings or set hours.
- Notifications and a chime when agents finish, per session or once all are done.
- The ⌃⌥⌘A shortcut follows your keyboard layout, AZERTY included.
- Settings window with a live preview: Overlay, Quiet Times, Notifications, Look, Agents and General.
- Released under the GNU GPL v3 or later.
