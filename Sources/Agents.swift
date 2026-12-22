import Foundation
import Observation
import SwiftUI

// MARK: - What we know about

enum ModelFamily: String, CaseIterable, Codable, Identifiable {
    case claude, chatgpt, gemini, mistral, local, other
    var id: String { rawValue }

    var name: String {
        switch self {
        case .claude: "Claude"
        case .chatgpt: "ChatGPT"
        case .gemini: "Gemini"
        case .mistral: "Mistral"
        case .local: "Local"
        case .other: "Other"
        }
    }

    var color: Color { Color(hex: hex) }
    var hex: String {
        switch self {
        case .claude: "F08A5D"
        case .chatgpt: "3EE0B0"
        case .gemini: "5B8DFF"
        case .mistral: "FFC145"
        case .local: "B583FF"
        case .other: "9AA7BA"
        }
    }

    /// The rings always show the big five; "Other" only appears while something uses it.
    static let core: [ModelFamily] = [.claude, .chatgpt, .gemini, .mistral, .local]

    static func classify(_ raw: String, connection: String? = nil) -> ModelFamily {
        var m = raw.lowercased()
        let c = (connection ?? "").lowercased()
        // opencode and Aider write "provider/model". Aider's "openai/" is also how it names any OpenAI-compatible server.
        if ["ollama/", "ollama_chat/", "lmstudio/", "lm_studio/"].contains(where: m.hasPrefix) { return .local }
        if m.hasSuffix(":free") { m = String(m.dropLast(5)) }
        if m.hasPrefix("openai/") {
            let family = classify(String(m.dropFirst(7)), connection: connection)
            return family == .other ? .chatgpt : family
        }
        let base = m.split(separator: "/").last.map(String.init) ?? m
        if c.contains("ollama") || c.contains("lmstudio") || c.contains("lm-studio") || c.contains("local") { return .local }
        if m.hasPrefix("claude") || m.contains("anthropic") || m.contains("opus") || m.contains("sonnet") || m.contains("haiku") || m.contains("fable") { return .claude }
        if ["gpt", "chatgpt", "o1", "o3", "o4"].contains(where: base.hasPrefix) || m.contains("codex") || m.contains("openai") { return .chatgpt }
        if m.contains("gemini") || m.contains("google") { return .gemini }
        if m.contains("mistral") || m.contains("codestral") || m.contains("devstral") || m.contains("magistral") || m.contains("ministral") || m.contains("mixtral") || m.contains("pixtral") { return .mistral }
        if m.contains("llama") || m.contains("qwen") || m.contains("gemma") || m.contains("deepseek") || m.contains("phi") || m.contains(":") || m.contains("gguf") || m.contains("mlx") { return .local }
        return m.isEmpty ? .other : .other
    }
}

enum Harness: String, CaseIterable, Codable, Identifiable {
    case claudeCode, codex, craftAgents, antigravity, geminiCLI, yab, agentSDK, cursor, opencode, mistralVibe, aider
    var id: String { rawValue }

    var name: String {
        switch self {
        case .claudeCode: "Claude Code"
        case .codex: "Codex"
        case .craftAgents: "Craft Agents"
        case .antigravity: "Antigravity"
        case .geminiCLI: "Gemini CLI"
        case .yab: "Yab"
        case .agentSDK: "Agent SDK"
        case .cursor: "Cursor"
        case .opencode: "opencode"
        case .mistralVibe: "Mistral Vibe"
        case .aider: "Aider"
        }
    }

    var symbol: String {
        switch self {
        case .claudeCode: "terminal.fill"
        case .codex: "chevron.left.forwardslash.chevron.right"
        case .craftAgents: "square.stack.3d.up.fill"
        case .antigravity: "atom"
        case .geminiCLI: "apple.terminal.fill"
        case .yab: "globe"
        case .agentSDK: "cpu.fill"
        case .cursor: "cursorarrow.rays"
        case .opencode: "curlybraces"
        case .mistralVibe: "wind"
        case .aider: "wrench.and.screwdriver.fill"
        }
    }

    /// Where its transcripts live, for the Agents pane.
    var source: String {
        switch self {
        case .claudeCode: "~/.claude/projects"
        case .codex: "~/.codex/sessions"
        case .craftAgents: "~/.craft-agent/workspaces"
        case .antigravity: "~/.gemini/antigravity"
        case .geminiCLI: "~/.gemini/tmp"
        case .yab: "~/.claude/projects (Yab agent)"
        case .agentSDK: "~/.claude/projects (other SDK apps)"
        case .cursor: "~/.cursor/chats, ~/.cursor/projects"
        case .opencode: "~/.local/share/opencode"
        case .mistralVibe: "~/.vibe/logs/session"
        case .aider: ".aider.chat.history.md in each project"
        }
    }
}

struct AgentSession: Identifiable, Equatable {
    var id: String
    var harness: AnyHarness
    var model: ModelFamily
    var modelName: String
    var title: String
    var activity: String?
    var lastWrite: Date
    var working: Bool
    /// The agent ended its turn, as opposed to falling silent (often: waiting for you).
    var ended = false
    /// Set on sessions that just stopped: how long their stretch of work lasted.
    var workedFor: TimeInterval?
    /// The project folder the agent works in, when the transcript says.
    var cwd: String?
    /// What it used so far; nil when its transcript records no usage.
    var tokens: TokenUsage?
    /// The file it was read from. opencode keeps every session in one database, so its ids add the session after a "#".
    var transcript: String { id.range(of: ".db#", options: .backwards).map { String(id[..<$0.upperBound].dropLast()) } ?? id }
}

// MARK: - Scanning transcripts

/// Reads the transcripts every harness writes while it works. A file that is still being written,
/// and whose last turn has not ended, is an agent at work. Nothing here needs special permissions.
final class TranscriptScanner: @unchecked Sendable {
    let fm = FileManager.default
    /// Where the harnesses keep their folders (`.claude`, `.codex`, …): the home folder, or a temporary one in tests.
    let home: URL
    private var cache: [String: (Date, Parsed)] = [:]
    private let tokenCounter = TokenCounter()

    /// The folders running Aiders work in; tests pass their own.
    let aiderFolders: () -> [String]
    /// Project folders any harness has worked in since the app started: where Aider's history files may be.
    var projectFolders: Set<String> = []
    /// Sessions read from a database, kept until it changes.
    var databaseCache: [String: (Date, [DatabaseSession])] = [:]
    /// Files in the folders of your own harnesses that turned out to be in the format chosen for them.
    var recognised: Set<String> = []

    init(root: URL = FileManager.default.homeDirectoryForCurrentUser, aiderFolders: @escaping () -> [String] = AiderProcesses.folders) {
        home = root
        self.aiderFolders = aiderFolders
    }

    struct Parsed {
        var model = ""
        var connection: String?
        var title: String?
        var activity: String?
        var ended = false
        var entrypoint: String?
        var sdkSessionId: String?
        var cwd: String?
        /// The last thing the agent did was call a tool that has not answered yet: a long build or test run.
        var pending = false
    }

    /// `recent` is how far back finished sessions are kept (they fade out on the outer ring);
    /// `silence` is how long a mid-turn agent may stay quiet and still count as working;
    /// `custom` are the harnesses you added yourself.
    func scan(recent: TimeInterval, silence: TimeInterval, custom: [CustomHarness] = [], now: Date = Date()) -> [AgentSession] {
        var out: [AgentSession] = []
        var craftBySdk: [String: Int] = [:]
        /// The transcript that holds each session's usage records, by session id.
        var tokenSources: [String: (URL, TokenFormat)] = [:]

        // Craft Agents keeps one session.jsonl per session, with the model in its first line.
        for (url, mtime) in files(in: home.appendingPathComponent(".craft-agent/workspaces"), depthPattern: ["*", "sessions", "*", "session.jsonl"], newerThan: now.addingTimeInterval(-max(recent, 86_400))) {
            let p = parsed(url, mtime) { parseCraft($0) }
            if let sdk = p.sdkSessionId { craftBySdk[sdk] = out.count }
            let ws = url.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
            out.append(AgentSession(id: url.path, harness: .craftAgents, model: .classify(p.model, connection: p.connection),
                                    modelName: p.model, title: p.title ?? ws, activity: p.activity,
                                    lastWrite: mtime, working: isWorking(mtime, ended: p.ended, now: now, quiet: 45)))
            out[out.count - 1].ended = p.ended
            out[out.count - 1].cwd = p.cwd
        }

        // Claude Code, plus everything built on the Claude Agent SDK (Craft Agents, Yab), writes here.
        for (url, fileTime) in files(in: home.appendingPathComponent(".claude/projects"), depthPattern: ["*", "*.jsonl"], newerThan: now.addingTimeInterval(-max(recent, 3600))) {
            let p = parsed(url, fileTime) { parseClaude($0) }
            let sessionId = url.deletingPathExtension().lastPathComponent
            // Subagents write their own transcripts while the main one waits for them.
            let mtime = p.ended ? fileTime : helpersWrote(url, since: fileTime)
            let working = isWorking(mtime, ended: p.ended, now: now, quiet: silence, pending: p.pending)
            if let i = craftBySdk[sessionId] {
                // The same Craft session, seen through the SDK's own transcript, which is written live.
                out[i].lastWrite = max(out[i].lastWrite, mtime)
                out[i].working = working
                out[i].ended = p.ended
                if out[i].cwd == nil { out[i].cwd = p.cwd }
                tokenSources[out[i].id] = (url, .claude)
                out[i].activity = working ? (p.activity ?? out[i].activity) : nil
                if out[i].modelName.isEmpty { out[i].modelName = p.model; out[i].model = .classify(p.model) }
                continue
            }
            let dir = url.deletingLastPathComponent().lastPathComponent
            let harness: AnyHarness
            switch p.entrypoint ?? "cli" {
            case _ where dir.contains("Yab-agent"): harness = .yab
            case _ where dir.contains("-craft-agent-workspaces-"): harness = .craftAgents
            case "sdk-ts", "sdk-py", "sdk-cli": harness = .agentSDK
            default: harness = .claudeCode
            }
            out.append(AgentSession(id: url.path, harness: harness, model: .classify(p.model), modelName: p.model,
                                    title: p.title ?? harness.name, activity: p.activity, lastWrite: mtime, working: working, ended: p.ended, cwd: p.cwd))
            tokenSources[url.path] = (url, .claude)
        }

        // Codex files its rollouts by date, so only today's and yesterday's folders matter.
        for day in [now, now.addingTimeInterval(-86_400)] {
            let c = Calendar.current.dateComponents([.year, .month, .day], from: day)
            let dir = home.appendingPathComponent(String(format: ".codex/sessions/%04d/%02d/%02d", c.year!, c.month!, c.day!))
            for (url, mtime) in files(in: dir, depthPattern: ["*.jsonl"], newerThan: now.addingTimeInterval(-max(recent, Self.pendingGrace))) {
                let p = parsed(url, mtime) { parseCodex($0) }
                out.append(AgentSession(id: url.path, harness: .codex, model: .classify(p.model.isEmpty ? "gpt" : p.model), modelName: p.model,
                                        title: p.title ?? "Codex", activity: p.activity, lastWrite: mtime,
                                        working: isWorking(mtime, ended: p.ended, now: now, quiet: silence, pending: p.pending), ended: p.ended, cwd: p.cwd))
                tokenSources[url.path] = (url, .codex)
            }
        }

        // Antigravity keeps a step-by-step transcript per conversation in its brain folder.
        for root in [".gemini/antigravity", ".gemini/antigravity-ide"] {
            let base = home.appendingPathComponent(root)
            var seen: Set<String> = []
            for (url, mtime) in files(in: base.appendingPathComponent("brain"), depthPattern: ["*", ".system_generated", "logs", "transcript.jsonl"], newerThan: now.addingTimeInterval(-max(recent, Self.pendingGrace))) {
                let id = url.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
                seen.insert(id)
                var p = parsed(url, mtime) { parseAntigravity($0) }
                if let t = annotationTitle(base.appendingPathComponent("annotations/\(id).pbtxt")) { p.title = t }
                // Antigravity sometimes writes a reply without tools mid-turn, then carries on within seconds.
                if p.ended && now.timeIntervalSince(mtime) < 10 { p.ended = false; p.pending = true }
                out.append(AgentSession(id: url.path, harness: .antigravity, model: .classify(p.model.isEmpty ? "gemini" : p.model),
                                        modelName: p.model, title: p.title ?? "Antigravity", activity: p.activity, lastWrite: mtime,
                                        working: isWorking(mtime, ended: p.ended, now: now, quiet: silence, pending: p.pending), ended: p.ended))
            }
            // Older conversations without a readable transcript: only the timestamp tells.
            for ext in ["*.pb", "*.db"] {
                for (url, mtime) in files(in: base.appendingPathComponent("conversations"), depthPattern: [ext], newerThan: now.addingTimeInterval(-recent))
                where !seen.contains(url.deletingPathExtension().lastPathComponent) {
                    out.append(AgentSession(id: url.path, harness: .antigravity, model: .gemini, modelName: "gemini", title: "Antigravity",
                                            activity: nil, lastWrite: mtime, working: now.timeIntervalSince(mtime) < 30))
                }
            }
        }
        // Gemini CLI rewrites one whole JSON file, so only the timestamp tells.
        for (url, mtime) in files(in: home.appendingPathComponent(".gemini/tmp"), depthPattern: ["*", "chats", "*.json"], newerThan: now.addingTimeInterval(-recent)) {
            let project = url.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
            out.append(AgentSession(id: url.path, harness: .geminiCLI, model: .gemini, modelName: "gemini", title: project,
                                    activity: nil, lastWrite: mtime, working: now.timeIntervalSince(mtime) < 30))
        }

        // Cursor, opencode, Mistral Vibe and Aider: MoreHarnesses.swift.
        out += cursorSessions(recent: recent, silence: silence, now: now)
        out += opencodeSessions(recent: recent, silence: silence, now: now)
        out += vibeSessions(recent: recent, silence: silence, now: now)
        addCustomSessions(custom, to: &out, tokenSources: &tokenSources, recent: recent, silence: silence, now: now)
        projectFolders.formUnion(out.compactMap(\.cwd))
        out += aiderSessions(recent: recent, silence: silence, now: now)

        return tokenCounter.attach(to: out.filter { $0.working || now.timeIntervalSince($0.lastWrite) < recent }, from: tokenSources)
    }

    /// How long a pending tool call keeps an agent working. File cutoffs for harnesses that detect pending tools must reach this far.
    static let pendingGrace: TimeInterval = 900

    /// A tool that is still running (a build, tests, a long download) keeps the agent at work for up to 15 minutes of silence.
    func isWorking(_ mtime: Date, ended: Bool, now: Date, quiet: TimeInterval, pending: Bool = false) -> Bool {
        if ended { return false }
        return now.timeIntervalSince(mtime) < (pending ? max(quiet, Self.pendingGrace) : quiet)
    }

    /// When the subagents of a Claude Code transcript last wrote, or `time` when that is later.
    func helpersWrote(_ url: URL, since time: Date) -> Date {
        files(in: url.deletingPathExtension().appendingPathComponent("subagents"), depthPattern: ["*.jsonl"], newerThan: time).map(\.1).max() ?? time
    }

    func parsed(_ url: URL, _ mtime: Date, _ parse: (URL) -> Parsed) -> Parsed {
        if let (m, p) = cache[url.path], m == mtime { return p }
        let p = parse(url)
        cache[url.path] = (mtime, p)
        return p
    }

    /// Files under `root` matching a path pattern of components ("*" or "*.ext" or a literal), with their mtimes.
    func files(in root: URL, depthPattern: [String], newerThan: Date) -> [(URL, Date)] {
        var level: [URL] = [root]
        for (i, part) in depthPattern.enumerated() {
            let last = i == depthPattern.count - 1
            var next: [URL] = []
            for dir in level {
                if !part.contains("*") {
                    next.append(dir.appendingPathComponent(part))
                    continue
                }
                guard let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey], options: [.skipsHiddenFiles]) else { continue }
                let ext = part.hasPrefix("*.") ? String(part.dropFirst(2)) : nil
                for u in items {
                    if let ext { if u.pathExtension == ext { next.append(u) } }
                    else if !last { next.append(u) }
                }
            }
            level = next
        }
        return level.compactMap { u in
            guard let d = (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, d > newerThan else { return nil }
            return (u, d)
        }
    }

    // MARK: Parsers

    func tail(_ url: URL, bytes: Int = 400_000) -> String {
        guard let h = try? FileHandle(forReadingFrom: url) else { return "" }
        defer { try? h.close() }
        let size = (try? h.seekToEnd()) ?? 0
        try? h.seek(toOffset: size > UInt64(bytes) ? size - UInt64(bytes) : 0)
        let data = (try? h.readToEnd()) ?? Data()
        return String(decoding: data, as: UTF8.self)
    }

    func head(_ url: URL, bytes: Int = 64_000) -> String {
        guard let h = try? FileHandle(forReadingFrom: url) else { return "" }
        defer { try? h.close() }
        return String(decoding: (try? h.read(upToCount: bytes)) ?? Data(), as: UTF8.self)
    }

    func lastLines(_ text: String, _ n: Int) -> [[String: Any]] {
        var out: [[String: Any]] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: true).reversed() {
            guard let obj = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { continue }
            out.append(obj)
            if out.count >= n { break }
        }
        return out
    }

    /// The value of the last `"key":"…"` in a blob of JSON lines, without parsing all of it.
    func lastValue(_ key: String, in text: String, skip: (String) -> Bool = { _ in false }) -> String? {
        let needle = "\"\(key)\":\""
        var end = text.endIndex
        while let r = text.range(of: needle, options: .backwards, range: text.startIndex..<end) {
            if let close = text[r.upperBound...].firstIndex(of: "\"") {
                let v = String(text[r.upperBound..<close])
                if !skip(v) { return v }
            }
            end = r.lowerBound
        }
        return nil
    }

    func project(_ cwd: String?) -> String? {
        guard let cwd, !cwd.isEmpty, cwd != "/" else { return nil }
        let name = (cwd as NSString).lastPathComponent
        return name == NSUserName() ? "Home" : name
    }

    func parseClaude(_ url: URL) -> Parsed {
        let t = tail(url)
        var p = Parsed()
        p.model = lastValue("model", in: t) { $0.hasPrefix("<") } ?? ""
        p.entrypoint = lastValue("entrypoint", in: t)
        p.cwd = lastValue("cwd", in: t)
        p.title = lastValue("customTitle", in: t) ?? project(p.cwd)
        if let r = t.range(of: "\"type\":\"tool_use\"", options: .backwards),
           let n = t.range(of: "\"name\":\"", range: r.upperBound..<t.endIndex),
           let close = t[n.upperBound...].firstIndex(of: "\"") {
            p.activity = friendlyTool(String(t[n.upperBound..<close]))
        }
        for obj in lastLines(t, 12) {
            let type = obj["type"] as? String ?? ""
            if type == "assistant" {
                let msg = obj["message"] as? [String: Any]
                p.ended = (msg?["stop_reason"] as? String) == "end_turn"
                let blocks = msg?["content"] as? [[String: Any]] ?? []
                p.pending = blocks.contains { $0["type"] as? String == "tool_use" }
                break
            }
            if type == "system" {
                let sub = obj["subtype"] as? String ?? ""
                if ["stop_hook_summary", "turn_duration"].contains(sub) { p.ended = true; break }
                continue
            }
            if type == "user" {
                let text = String(describing: obj["message"] ?? "")
                p.ended = text.contains("[Request interrupted")
                break
            }
        }
        if p.ended { p.activity = nil }
        return p
    }

    func parseCodex(_ url: URL) -> Parsed {
        let t = tail(url, bytes: 200_000)
        var p = Parsed()
        p.model = lastValue("model", in: t) ?? lastValue("model", in: head(url)) ?? ""
        p.cwd = lastValue("cwd", in: head(url))
        p.title = project(p.cwd)
        p.activity = lastValue("name", in: t).map(friendlyTool)
        for obj in lastLines(t, 6) {
            let payload = obj["payload"] as? [String: Any]
            let kind = payload?["type"] as? String ?? ""
            if ["task_complete", "turn_aborted", "shutdown_complete"].contains(kind) { p.ended = true; break }
            if ["token_count", "thread_settings_applied"].contains(kind) || obj["type"] as? String == "token_usage_record" { continue }
            p.pending = ["function_call", "custom_tool_call", "local_shell_call", "exec_command_begin"].contains(kind)
            break
        }
        if p.ended { p.activity = nil }
        return p
    }

    private func parseCraft(_ url: URL) -> Parsed {
        var p = Parsed()
        if let first = head(url).split(separator: "\n").first,
           let obj = try? JSONSerialization.jsonObject(with: Data(first.utf8)) as? [String: Any] {
            p.model = obj["model"] as? String ?? ""
            p.connection = obj["llmConnection"] as? String
            p.sdkSessionId = obj["sdkSessionId"] as? String
            p.cwd = (obj["workingDirectory"] as? String).map { ($0 as NSString).expandingTildeInPath }
            let name = obj["name"] as? String
            p.title = name?.isEmpty == false ? name : project(obj["workingDirectory"] as? String)
        }
        if let last = lastLines(tail(url, bytes: 120_000), 1).first {
            let tool = last["toolName"] as? String
            p.activity = tool.map(friendlyTool)
            p.ended = (last["type"] as? String) == "assistant" && tool == nil
        }
        return p
    }

    /// Antigravity steps: a model response that calls no tools ends the turn.
    private func parseAntigravity(_ url: URL) -> Parsed {
        var p = Parsed()
        let t = tail(url)
        p.model = lastValue("model", in: t) ?? ""
        let bookkeeping: Set<String> = ["update_focus", "update_steps", "task_boundary", "notify_user"]
        let steps = lastLines(t, 40)
        if let last = steps.first(where: { $0["type"] as? String != "SYSTEM_MESSAGE" }) {
            let calls = (last["tool_calls"] as? [Any])?.isEmpty == false
            p.ended = last["type"] as? String == "PLANNER_RESPONSE" && !calls
            p.pending = last["type"] as? String == "PLANNER_RESPONSE" && calls
        }
        for obj in steps {
            if let calls = obj["tool_calls"] as? [[String: Any]],
               let name = calls.compactMap({ $0["name"] as? String }).last(where: { !bookkeeping.contains($0) }) {
                p.activity = friendlyTool(name)
                break
            }
        }
        if p.title == nil, let first = head(url, bytes: 16_000).split(separator: "\n").first,
           let obj = try? JSONSerialization.jsonObject(with: Data(first.utf8)) as? [String: Any],
           let content = obj["content"] as? String {
            let req = content.components(separatedBy: "<USER_REQUEST>").dropFirst().first?.components(separatedBy: "</USER_REQUEST>").first ?? content
            let line = req.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n").first.map(String.init) ?? ""
            if !line.isEmpty { p.title = String(line.prefix(48)) }
        }
        if p.ended { p.activity = nil }
        return p
    }

    private func annotationTitle(_ url: URL) -> String? {
        guard let s = try? String(contentsOf: url, encoding: .utf8),
              let r = s.range(of: "title:\""), let end = s[r.upperBound...].firstIndex(of: "\"") else { return nil }
        let t = String(s[r.upperBound..<end])
        return t.isEmpty ? nil : t
    }

    func friendlyTool(_ raw: String) -> String {
        if raw.hasPrefix("mcp__") {
            let parts = raw.split(separator: "_", omittingEmptySubsequences: true)
            return parts.last.map { String($0).replacingOccurrences(of: "-", with: " ") } ?? raw
        }
        switch raw {
        case "Bash", "shell", "exec_command", "local_shell", "run_command": return "running commands"
        case "Read", "read_file", "view_file", "view_file_outline": return "reading"
        case "Edit", "Write", "MultiEdit", "apply_patch", "NotebookEdit", "write_to_file", "replace_file_content", "multi_replace_file_content": return "editing"
        case "Grep", "Glob", "grep", "find", "grep_search", "find_by_name", "list_dir": return "searching"
        case "WebSearch", "WebFetch", "web_search", "read_url_content", "search_web": return "on the web"
        case "Agent", "Task": return "delegating"
        default: return raw.replacingOccurrences(of: "_", with: " ").lowercased()
        }
    }
}

// MARK: - Live state

@MainActor @Observable
final class AgentMonitor {
    private(set) var sessions: [AgentSession] = []
    /// When the current stretch of work started, for the elapsed-time readout.
    private(set) var busySince: Date?
    private(set) var lastFinished: Date?
    /// Which harnesses the Agents pane lists.
    let harnesses = HarnessList()
    var demo = false { didSet { publish(raw) } }
    var enabled: Set<Harness> = Set(Harness.allCases) { didSet { publish(raw) } }
    /// The harnesses you added yourself, the ones turned off included: those keep claiming their sessions.
    var custom: [CustomHarness] = [] {
        didSet {
            guard custom != oldValue else { return }
            publish(raw)
            tick()
        }
    }
    var silence: TimeInterval = 120
    var onChange: (() -> Void)?
    /// Sessions that just stopped working, so they can be announced.
    var onFinished: (([AgentSession]) -> Void)?
    /// When each working session started its current stretch of work.
    private(set) var workingSince: [String: Date] = [:]

    private var raw: [AgentSession] = []
    private let scanner = TranscriptScanner()
    private var timer: Timer?
    private let queue = DispatchQueue(label: "agentshade.scan", qos: .utility)

    var working: [AgentSession] { sessions.filter(\.working) }

    /// The longest stretch any session has been working right now.
    var longestRun: TimeInterval {
        let now = Date()
        return working.compactMap { workingSince[$0.id].map { now.timeIntervalSince($0) } }.max() ?? 0
    }
    var isBusy: Bool { !working.isEmpty }

    func start() {
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    func scanNow() -> [AgentSession] {
        scanner.scan(recent: 600, silence: silence, custom: custom)
    }

    private func tick() {
        let silence = self.silence, custom = self.custom
        queue.async { [scanner] in
            let found = scanner.scan(recent: 600, silence: silence, custom: custom)
            Task { @MainActor [weak self] in self?.publish(found) }
        }
    }

    private func publish(_ found: [AgentSession]) {
        raw = found
        var list = Self.shown(found, enabled: enabled, custom: custom)
        if demo { list += AgentMonitor.demoSessions() }
        list.sort { ($0.harness.id, $0.title) < ($1.harness.id, $1.title) }
        let wasBusy = isBusy
        let before = Set(sessions.filter(\.working).map(\.id))
        let now = Date()
        var finished: [AgentSession] = []
        for sess in list {
            if sess.working { if workingSince[sess.id] == nil { workingSince[sess.id] = now } }
            else if before.contains(sess.id) {
                var f = sess
                f.workedFor = workingSince[sess.id].map { now.timeIntervalSince($0) }
                if !sess.id.hasPrefix("demo-") { finished.append(f) }
            }
        }
        for id in workingSince.keys where !list.contains(where: { $0.id == id && $0.working }) { workingSince[id] = nil }
        if list != sessions { sessions = list }
        if isBusy && !wasBusy { busySince = Date() }
        if !isBusy && wasBusy { lastFinished = Date(); busySince = nil }
        if isBusy && busySince == nil { busySince = Date() }
        if !finished.isEmpty { onFinished?(finished) }
        onChange?()
    }

    /// The sessions of harnesses that are turned on, under the name and symbol your own ones have now.
    nonisolated static func shown(_ found: [AgentSession], enabled: Set<Harness>, custom: [CustomHarness]) -> [AgentSession] {
        found.compactMap { s in
            switch s.harness {
            case .builtIn(let h): return enabled.contains(h) ? s : nil
            case .custom(let c):
                guard let now = custom.first(where: { $0.id == c.id }), now.isOn else { return nil }
                var s = s
                s.harness = .custom(now)
                return s
            }
        }
    }

    /// Sample agents, for the preview, the --render option and Demo mode.
    nonisolated static func demoSessions(now: Date = Date()) -> [AgentSession] {
        func s(_ h: AnyHarness, _ m: ModelFamily, _ name: String, _ title: String, _ act: String?, working: Bool = true, tokens: TokenUsage? = nil) -> AgentSession {
            AgentSession(id: "demo-\(h.id)-\(title)", harness: h, model: m, modelName: name, title: title, activity: act,
                         lastWrite: now, working: working, tokens: tokens)
        }
        func used(_ input: Int, _ output: Int, _ read: Int, _ write: Int, _ minutes: Double) -> TokenUsage {
            .sample(input: input, output: output, cacheRead: read, cacheWrite: write, minutes: minutes, turns: 10 + Int(minutes / 3), now: now)
        }
        return [
            s(.claudeCode, .claude, "claude-opus-5-5", "agentshade", "editing", tokens: used(18_420, 96_310, 6_842_900, 412_760, 94)),
            s(.claudeCode, .claude, "claude-sonnet-5-5", "dayshade", "running commands", tokens: used(7_930, 41_280, 2_317_400, 188_050, 47)),
            s(.codex, .chatgpt, "gpt-6.1", "invoice-service", "reading", tokens: used(143_200, 28_640, 1_096_700, 0, 33)),
            s(.craftAgents, .claude, "claude-opus-5-5", "Weekly planning", "searching", tokens: used(4_110, 22_470, 864_300, 97_600, 21)),
            s(.craftAgents, .local, "qwen3:32b", "Draft newsletter", "editing"),
            s(.craftAgents, .mistral, "mistral-large", "Translate course", nil, working: false),
            s(.antigravity, .gemini, "gemini-3-pro", "Antigravity", "editing"),
            s(.yab, .claude, "claude-haiku-5-5", "Research", "on the web", tokens: used(2_860, 9_740, 318_200, 54_900, 12)),
        ]
    }
}
