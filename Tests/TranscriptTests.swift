import Foundation

/// Synthetic transcripts written into a temporary root; the scanner never sees the real home folder.
func transcriptTests() {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("agentshade-tests-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }
    let now = Date()

    func write(_ path: String, _ lines: [String], age: TimeInterval) {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
        try? fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
    }

    let user = #"{"type":"user","cwd":"/tmp/projA","entrypoint":"cli","message":{"role":"user","content":"hi"}}"#
    // Claude Code: last assistant message calls a tool that has not answered yet.
    write(".claude/projects/-tmp-projA/pending.jsonl", [user,
        #"{"type":"assistant","cwd":"/tmp/projA","message":{"model":"claude-opus-4","stop_reason":"tool_use","content":[{"type":"tool_use","name":"Bash","id":"t1"}]}}"#], age: 30)
    // Claude Code: ended turn.
    write(".claude/projects/-tmp-projB/ended.jsonl", [user,
        #"{"type":"assistant","cwd":"/tmp/projB","message":{"model":"claude-opus-4","stop_reason":"end_turn","content":[{"type":"text","text":"done"}]}}"#], age: 5)
    // Codex: task_complete today.
    let c = Calendar.current.dateComponents([.year, .month, .day], from: now)
    let codexDir = String(format: ".codex/sessions/%04d/%02d/%02d", c.year!, c.month!, c.day!)
    write("\(codexDir)/rollout-a.jsonl", [
        #"{"type":"session_meta","payload":{"type":"session_meta","cwd":"/tmp/projC","model":"gpt-5"}}"#,
        #"{"type":"event_msg","payload":{"type":"task_complete"}}"#], age: 5)
    // Craft + SDK transcript sharing sdkSessionId.
    write(".craft-agent/workspaces/ws1/sessions/s1/session.jsonl", [
        #"{"name":"Craft Name","model":"claude-sonnet-4","sdkSessionId":"sdk-123","workingDirectory":"/tmp/projD"}"#,
        #"{"type":"assistant"}"#], age: 20)
    write(".claude/projects/-craft-agent-workspaces-ws1/sdk-123.jsonl", [user,
        #"{"type":"assistant","message":{"model":"claude-sonnet-4","stop_reason":"tool_use","content":[{"type":"tool_use","name":"Read"}]}}"#], age: 5)

    let sessions = TranscriptScanner(root: root).scan(recent: 600, silence: 120, now: now)
    func session(_ suffix: String) -> AgentSession? { sessions.first { $0.id.hasSuffix(suffix) } }

    check(session("pending.jsonl")?.working == true, "Claude Code turn with a pending tool reads working")
    check(session("ended.jsonl") != nil && session("ended.jsonl")?.working == false, "Claude Code end_turn reads not working")
    check(session("rollout-a.jsonl") != nil && session("rollout-a.jsonl")?.working == false, "Codex task_complete reads not working")
    check(sessions.filter { $0.harness == .craftAgents }.count == 1, "Craft + SDK transcript with one sdkSessionId yield one session")
    check(session("session.jsonl")?.title == "Craft Name", "merged Craft session keeps Craft's name")
    check(session("session.jsonl")?.working == true, "merged Craft session takes the SDK transcript's working state")
    check(TranscriptScanner(root: root.appendingPathComponent("missing")).scan(recent: 600, silence: 120, now: now).isEmpty,
          "missing directories under the root give no sessions")
}
