import Foundation

/// A tool call that has not answered keeps an agent working for 900 s of silence; finished sessions leave after `recent`.
func pendingTests() {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("agentshade-pending-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }
    let now = Date()
    let c = Calendar.current.dateComponents([.year, .month, .day], from: now)
    let codexDir = String(format: ".codex/sessions/%04d/%02d/%02d", c.year!, c.month!, c.day!)
    let agyDir = ".gemini/antigravity/brain"

    func write(_ path: String, _ lines: [String], age: TimeInterval) {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
        try? fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
    }

    let codexMeta = #"{"type":"session_meta","payload":{"type":"session_meta","cwd":"/tmp/p","model":"gpt-5"}}"#
    let codexCall = #"{"type":"response_item","payload":{"type":"function_call","name":"shell"}}"#
    let codexDone = #"{"type":"event_msg","payload":{"type":"task_complete"}}"#
    let claudeUser = #"{"type":"user","cwd":"/tmp/p","entrypoint":"cli","message":{"role":"user","content":"hi"}}"#
    let claudeCall = #"{"type":"assistant","cwd":"/tmp/p","message":{"model":"claude-opus-4","stop_reason":"tool_use","content":[{"type":"tool_use","name":"Bash","id":"t1"}]}}"#
    let claudeDone = #"{"type":"assistant","cwd":"/tmp/p","message":{"model":"claude-opus-4","stop_reason":"end_turn","content":[{"type":"text","text":"done"}]}}"#
    let agyCall = #"{"type":"PLANNER_RESPONSE","model":"gemini-3","tool_calls":[{"name":"run_command"}]}"#
    let agyDone = #"{"type":"PLANNER_RESPONSE","model":"gemini-3","content":"done"}"#

    for age in [660.0, 901.0] {
        let tag = Int(age)
        write("\(codexDir)/rollout-pending-\(tag).jsonl", [codexMeta, codexCall], age: age)
        write("\(codexDir)/rollout-ended-\(tag).jsonl", [codexMeta, codexDone], age: age)
        write(".claude/projects/-tmp-pend\(tag)/pending.jsonl", [claudeUser, claudeCall], age: age)
        write(".claude/projects/-tmp-end\(tag)/ended.jsonl", [claudeUser, claudeDone], age: age)
        write("\(agyDir)/agy-pend-\(tag)/.system_generated/logs/transcript.jsonl", [agyCall], age: age)
        write("\(agyDir)/agy-end-\(tag)/.system_generated/logs/transcript.jsonl", [agyDone], age: age)
    }

    let sessions = TranscriptScanner(root: root).scan(recent: 600, silence: 120, now: now)
    func session(_ part: String) -> AgentSession? { sessions.first { $0.id.contains(part) } }

    check(session("rollout-pending-660")?.working == true, "Codex pending tool silent 660 s reads working")
    check(session("agy-pend-660/")?.harness == .antigravity && session("agy-pend-660/")?.working == true, "Antigravity pending tool silent 660 s reads working")
    check(session("-tmp-pend660/")?.working == true, "Claude Code pending tool silent 660 s reads working")

    check(session("rollout-pending-901")?.working != true, "Codex pending tool silent 901 s no longer working")
    check(session("agy-pend-901/")?.working != true, "Antigravity pending tool silent 901 s no longer working")
    check(session("-tmp-pend901/")?.working != true, "Claude Code pending tool silent 901 s no longer working")

    check(session("rollout-ended-660") == nil, "Codex ended turn 660 s old is not returned")
    check(session("-tmp-end660/") == nil, "Claude Code ended turn 660 s old is not returned")
    check(session("agy-end-660/") == nil, "Antigravity ended turn 660 s old is not returned")
}
