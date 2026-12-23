# Where it looks

Agentshade reads the transcripts each harness writes while it works. A transcript that is still growing, and whose turn has not ended, is an agent at work. The same files say which model it uses, which project it is in and which tool it is running. This needs no hooks, no plug-ins and no permissions.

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

## Notes per harness

**Gemini CLI** rewrites one whole file per chat. That only shows *that* it is busy, not the model or the tool.

**Cursor's command and opencode** keep their sessions in a database. Agentshade reads a temporary copy, so it never locks theirs, and deletes the copy at once.

**Aider** keeps no central list of its sessions. Agentshade looks in the folders where running Aiders work (from the list of your own processes) and in those where another harness has worked. It skips projects in Desktop, Documents, Downloads, Library and on other disks, because macOS would ask you for permission.

**A harness of your own** never shows a session twice. When its folder overlaps a built-in one, its sessions in that folder carry your harness's name instead, and turning it off hides them. Craft Agents and Yab sessions keep their own names. You add one in [Settings › Agents](settings.md#agents). Does your agent app write its transcripts somewhere else? [Share a harness recipe](https://github.com/CoachSteff/feedback/issues/new?template=harness-agentshade.yml), so it can be built in.

## Your notes

The night sky reads `~/Developer/LeftBrain` when it exists. Choose any other folder of Markdown notes under Settings › Look › Night sky.

How the readers work inside is in [Architecture](ARCHITECTURE.md#knowing-when-agents-work).
