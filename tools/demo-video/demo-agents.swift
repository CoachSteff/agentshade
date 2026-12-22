// Writes MADE-UP agent transcripts and a made-up notes vault for the demo video (B-033).
// Runs only inside the throwaway VM: it refuses to start unless /etc/agentshade-demo-vm exists.
//   demo-agents vault <folder>      a Notebook of empty-ish notes
//   demo-agents prepare             earlier turns of today's demo sessions, all finished
//   demo-agents run <script>        lines "<second> start|finish <agent>", in real time
//   demo-agents clean               removes the demo transcripts
import Foundation

let fm = FileManager.default
guard fm.fileExists(atPath: "/etc/agentshade-demo-vm") else { print("not the demo VM"); exit(9) }
let home = fm.homeDirectoryForCurrentUser
let iso: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()

struct Random { // the same numbers on every run
    var s: UInt64
    mutating func next(_ r: ClosedRange<Int>) -> Int { s = s &* 6364136223846793005 &+ 1442695040888963407; return r.lowerBound + Int((s >> 33) % UInt64(r.count)) }
}

final class Agent {
    enum Kind { case claude, codex, craft, antigravity }
    let kind: Kind, name: String, model: String, tools: [String], url: URL, uuid: String
    var rng: Random, context = 18_000, n = 0, total = (input: 0, cached: 0, output: 0, reasoning: 0), working = false

    init(_ kind: Kind, _ name: String, _ model: String, _ tools: [String], seed: UInt64) {
        self.kind = kind; self.name = name; self.model = model; self.tools = tools; rng = Random(s: seed)
        uuid = String(format: "00000000-0000-4000-8000-%012d", seed)
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let path = switch kind {
        case .claude: ".claude/projects/-Projects-\(name)/\(uuid).jsonl"
        case .codex: String(format: ".codex/sessions/%04d/%02d/%02d/rollout-demo-", c.year!, c.month!, c.day!) + uuid + ".jsonl"
        case .craft: ".craft-agent/workspaces/demo/sessions/\(uuid)/session.jsonl"
        case .antigravity: ".gemini/antigravity/brain/\(uuid)/.system_generated/logs/transcript.jsonl"
        }
        url = home.appendingPathComponent(path)
    }
    var cwd: String { "/Projects/\(name)" }

    func write(_ objects: [[String: Any]]) {
        try! fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !fm.fileExists(atPath: url.path) { fm.createFile(atPath: url.path, contents: nil) }
        let h = try! FileHandle(forWritingTo: url); defer { try? h.close() }
        try! h.seekToEnd()
        for o in objects {
            var line = String(decoding: try! JSONSerialization.data(withJSONObject: o, options: [.sortedKeys, .withoutEscapingSlashes]), as: UTF8.self)
            // Claude Code writes a tool call as type, id, name, input; readers rely on the type coming before the name.
            line = line.replacing(#/\{"id":"([^"]*)","input":\{\},"name":"([^"]*)","type":"tool_use"\}/#) { #"{"type":"tool_use","id":"\#($0.1)","name":"\#($0.2)","input":{}}"# }
            try! h.write(contentsOf: Data((line + "\n").utf8))
        }
    }

    private func claude(_ type: String, _ at: Date, _ message: [String: Any]) -> [String: Any] {
        n += 1
        return ["type": type, "uuid": "\(uuid)-\(n)", "sessionId": uuid, "timestamp": iso.string(from: at), "cwd": cwd, "entrypoint": "cli",
                "version": "demo", "message": message]
    }
    /// One model call's usage: the context grows and is mostly read back from the cache.
    private func usage() -> (input: Int, write: Int, read: Int, output: Int) {
        let write = rng.next(1_800...9_500), read = context
        context += write
        return (rng.next(120...900), write, read, rng.next(350...2_600))
    }

    func begin(_ at: Date) {
        working = true
        switch kind {
        case .claude: write([claude("user", at, ["role": "user", "content": "Demo request"])])
        case .codex:
            if !fm.fileExists(atPath: url.path) {
                write([["timestamp": iso.string(from: at), "type": "session_meta", "payload": ["id": uuid, "timestamp": iso.string(from: at), "cwd": cwd, "originator": "demo"]]])
            }
            write([["timestamp": iso.string(from: at), "type": "turn_context", "payload": ["cwd": cwd, "model": model]],
                   ["timestamp": iso.string(from: at), "type": "event_msg", "payload": ["type": "task_started"]],
                   ["timestamp": iso.string(from: at), "type": "event_msg", "payload": ["type": "user_message", "message": "Demo request"]]])
        case .craft:
            if !fm.fileExists(atPath: url.path) {
                write([["id": uuid, "name": name, "model": model, "llmConnection": model.contains(":") ? "ollama" : "demo", "workingDirectory": "/Projects/newsletter"]])
            }
            write([["type": "user", "content": "Demo request", "timestamp": Int(at.timeIntervalSince1970 * 1000)]])
        case .antigravity:
            write([["type": "USER_INPUT", "created_at": iso.string(from: at), "content": "<USER_REQUEST>\(name)</USER_REQUEST>"]])
        }
    }

    /// One step: a model call that uses a tool (or, at the end of a turn, only answers).
    func step(_ at: Date, last: Bool = false) {
        let tool = tools[n % tools.count], u = usage()
        switch kind {
        case .claude:
            let content: [[String: Any]] = last ? [["type": "text", "text": "Done."]] : [["type": "tool_use", "id": "toolu_demo\(n)", "name": tool, "input": [String: Any]()]]
            write([claude("assistant", at, ["id": "msg_demo_\(uuid)_\(n)", "type": "message", "role": "assistant", "model": model, "content": content,
                "stop_reason": last ? "end_turn" : "tool_use",
                "usage": ["input_tokens": u.input, "cache_creation_input_tokens": u.write, "cache_read_input_tokens": u.read, "output_tokens": u.output]])])
        case .codex:
            n += 1
            let input = u.input + u.write + u.read, reasoning = u.output / 3
            total.input += input; total.cached += u.read; total.output += u.output; total.reasoning += reasoning
            func counts(_ i: Int, _ c: Int, _ o: Int, _ r: Int) -> [String: Int] {
                ["input_tokens": i, "cached_input_tokens": c, "output_tokens": o, "reasoning_output_tokens": r, "total_tokens": i + o]
            }
            let ts = iso.string(from: at)
            write([last ? ["timestamp": ts, "type": "response_item", "payload": ["type": "message", "role": "assistant", "content": [["type": "output_text", "text": "Done."]]]]
                        : ["timestamp": ts, "type": "response_item", "payload": ["type": "function_call", "name": tool, "arguments": "{}", "call_id": "call_demo\(n)"]],
                   ["timestamp": ts, "type": "event_msg", "payload": ["type": "token_count", "info": [
                       "total_token_usage": counts(total.input, total.cached, total.output, total.reasoning),
                       "last_token_usage": counts(input, u.read, u.output, reasoning), "model_context_window": 400_000]]]])
            if last { write([["timestamp": ts, "type": "event_msg", "payload": ["type": "task_complete"]]]) }
        case .craft:
            n += 1
            write([last ? ["type": "assistant", "content": "Done.", "timestamp": Int(at.timeIntervalSince1970 * 1000)]
                        : ["type": "tool", "toolName": tool, "toolStatus": "executing", "timestamp": Int(at.timeIntervalSince1970 * 1000)]])
        case .antigravity:
            n += 1
            var o: [String: Any] = ["type": "PLANNER_RESPONSE", "created_at": iso.string(from: at), "model": model, "content": last ? "Done." : ""]
            if !last { o["tool_calls"] = [["name": tool]] }
            write([o])
        }
        if last { working = false }
    }
}

let agents: [String: Agent] = [
    "agentshade": Agent(.claude, "agentshade", "claude-opus-5-5", ["Read", "Edit", "Bash", "Edit"], seed: 11),
    "garden-planner": Agent(.claude, "garden-planner", "claude-sonnet-5-5", ["Grep", "Read", "Edit"], seed: 12),
    "invoice-service": Agent(.codex, "invoice-service", "gpt-6.1", ["shell", "apply_patch", "read_file"], seed: 13),
    "newsletter": Agent(.craft, "Draft newsletter", "qwen3:32b", ["Write", "Read", "Edit"], seed: 14),
    "workshop": Agent(.antigravity, "Plan the workshop", "gemini-3-pro", ["search_web", "view_file", "write_to_file"], seed: 15),
]

func clean() {
    for a in agents.values { try? fm.removeItem(at: a.url.deletingLastPathComponent()) }
    try? fm.removeItem(at: home.appendingPathComponent(".craft-agent/workspaces/demo"))
}

/// Three earlier turns between 55 and 14 minutes ago, so a session has a history but no longer shows on the rings.
func prepare() {
    clean()
    for a in agents.values where a.kind == .claude || a.kind == .codex {
        for (turn, start) in [-3300.0, -2300, -1300].enumerated() {
            var at = Date().addingTimeInterval(start)
            a.begin(at)
            let steps = 5 + turn * 2
            for i in 1...steps { at += Double(a.rng.next(20...70)); a.step(at, last: i == steps) }
        }
        try! fm.setAttributes([.modificationDate: Date().addingTimeInterval(-820)], ofItemAtPath: a.url.path)
    }
}

let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "clean": clean()
case "vault":
    let root = URL(fileURLWithPath: args[2]); var r = Random(s: 7)
    try? fm.removeItem(at: root)
    for (folder, count) in [("Journal", 80), ("Ideas", 30), ("Garden", 22), ("Recipes", 18), ("Reading", 11)] {
        let dir = root.appendingPathComponent(folder); try! fm.createDirectory(at: dir, withIntermediateDirectories: true)
        for i in 1...count {
            let links = (0..<r.next(0...3)).map { _ in "[[\(folder) \(r.next(1...count))]]" }.joined(separator: " ")
            let f = dir.appendingPathComponent("\(folder) \(i).md")
            try! "A made-up note. \(links)\n".write(to: f, atomically: true, encoding: .utf8)
            try! fm.setAttributes([.modificationDate: Date().addingTimeInterval(-Double(r.next(3_600...75_600)))], ofItemAtPath: f.path)
        }
    }
case "run":
    prepare()
    var plan: [(at: Double, what: String, who: Agent)] = []
    for line in try! String(contentsOfFile: args[2], encoding: .utf8).split(separator: "\n") {
        let w = line.split(separator: " ").map(String.init)
        if w.count == 3, let at = Double(w[0]), let who = agents[w[2]] { plan.append((at, w[1], who)) }
    }
    plan.sort { $0.at < $1.at }
    let t0 = Date(); var next: [String: Double] = [:]
    print("t0", t0.timeIntervalSince1970); fflush(stdout)
    while !plan.isEmpty || agents.values.contains(where: \.working) {
        let now = Date(), t = now.timeIntervalSince(t0)
        while let p = plan.first, p.at <= t {
            plan.removeFirst()
            print(String(format: "%.2f", t), p.what, p.who.name); fflush(stdout)
            if p.what == "start" { p.who.begin(now); p.who.step(now); next[p.who.uuid] = t + 3 } else { p.who.step(now, last: true) }
        }
        for a in agents.values where a.working && t >= next[a.uuid] ?? .infinity {
            a.step(now); next[a.uuid] = t + 2.5 + Double(a.rng.next(0...20)) / 10
        }
        Thread.sleep(forTimeInterval: 0.05)
    }
default: print("usage"); exit(1)
}
