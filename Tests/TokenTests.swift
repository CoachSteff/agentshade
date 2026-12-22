import Foundation

/// Token counts against made-up transcripts, whole and growing. The expected numbers are added up by hand in the comments.
func tokenTests() {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("agentshade-tokens-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }

    func write(_ path: String, _ text: String) -> URL {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? text.write(to: url, atomically: false, encoding: .utf8)
        return url
    }
    func append(_ text: String, to url: URL) {
        guard let h = try? FileHandle(forWritingTo: url) else { return }
        _ = try? h.seekToEnd()
        try? h.write(contentsOf: Data(text.utf8))
        try? h.close()
    }
    func at(_ s: Int) -> String { String(format: "2026-01-05T10:%02d:%02d.250Z", s / 60, s % 60) }
    func user(_ s: Int) -> String { #"{"type":"user","timestamp":"\#(at(s))","cwd":"/tmp/p","message":{"role":"user","content":"hi"}}"# + "\n" }
    /// One line of a Claude message, with the breakdowns real transcripts carry beside the four counts.
    func claude(_ id: String, _ i: Int, _ o: Int, _ w: Int, _ r: Int, _ s: Int, block: String = "text") -> String {
        #"{"type":"assistant","timestamp":"\#(at(s))","requestId":"req_\#(id)","message":{"id":"\#(id)","model":"claude-opus-5-5","stop_reason":"tool_use","content":[{"type":"\#(block)"}],"usage":{"input_tokens":\#(i),"output_tokens":\#(o),"cache_creation_input_tokens":\#(w),"cache_read_input_tokens":\#(r),"cache_creation":{"ephemeral_5m_input_tokens":\#(w)},"output_tokens_details":{"thinking_tokens":\#(o)},"iterations":[{"type":"message","input_tokens":\#(i),"output_tokens":\#(o),"cache_creation_input_tokens":\#(w),"cache_read_input_tokens":\#(r)}]}}}"# + "\n"
    }
    func codex(_ i: Int, _ cached: Int, _ o: Int, _ reasoning: Int, last: Int, _ s: Int, write: Int? = 0) -> String {
        let w = write.map { #""cache_write_input_tokens":\#($0),"# } ?? ""
        return #"{"type":"event_msg","timestamp":"\#(at(s))","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":\#(i),"cached_input_tokens":\#(cached),\#(w)"output_tokens":\#(o),"reasoning_output_tokens":\#(reasoning),"total_tokens":\#(i + o)},"last_token_usage":{"input_tokens":\#(last),"cached_input_tokens":0,"output_tokens":1,"reasoning_output_tokens":0,"total_tokens":\#(last + 1)}}}}"# + "\n"
    }
    func is_(_ u: TokenUsage?, _ i: Int, _ o: Int, _ r: Int?, _ w: Int?, total: Int, _ what: String, line: UInt = #line) {
        check(u?.input == i && u?.output == o && u?.cacheRead == r && u?.cacheWrite == w && u?.total == total,
              "tokens: \(what), got \(u.map { "\($0.input) \($0.output) \(String(describing: $0.cacheRead)) \(String(describing: $0.cacheWrite))" } ?? "nil")", line: line)
    }

    // Claude Code: message A over three lines, B over one, and A's id once more later on.
    let split = write("split.jsonl", user(0)
        + claude("A", 10, 200, 3000, 40_000, 5, block: "thinking") + claude("A", 10, 200, 3000, 40_000, 6) + claude("A", 10, 200, 3000, 40_000, 7, block: "tool_use")
        + user(8) + claude("B", 5, 50, 100, 43_000, 9))
    var ledger = TokenLedger(format: .claude)
    ledger.update(from: split)
    is_(ledger.usage, 15, 250, 83_000, 3100, total: 86_365, "a Claude message split over three lines counts once")
    check(ledger.usage?.points.map(\.total) == [0, 43_210, 86_365], "tokens: one chart point per change, from zero at the start")
    check(ledger.usage?.points.first?.time == (try? Date(at(0), strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))), "tokens: the chart starts when the session did")
    let before = ledger.usage
    ledger.update(from: split)
    check(ledger.usage == before, "tokens: scanning an unchanged file again adds nothing")
    // The last value seen for an id wins, also after other messages.
    append(claude("A", 10, 260, 3000, 40_000, 12), to: split)
    ledger.update(from: split)
    is_(ledger.usage, 15, 310, 83_000, 3100, total: 86_425, "a later line of the same message replaces its counts")

    // Growing: a new message, then one whose last line arrives in two halves.
    append(user(13) + claude("C", 1, 2, 3, 4, 14), to: split)
    ledger.update(from: split)
    is_(ledger.usage, 16, 312, 83_004, 3103, total: 86_435, "growth adds only the new records")
    let next = claude("D", 100, 200, 300, 400, 20)
    append(String(next.prefix(next.count / 2)), to: split)
    ledger.update(from: split)
    check(ledger.usage?.total == 86_435, "tokens: half a line waits")
    append(String(next.dropFirst(next.count / 2).dropLast()), to: split)
    ledger.update(from: split)
    check(ledger.usage?.total == 86_435, "tokens: a line without its newline waits")
    append("\n", to: split)
    ledger.update(from: split)
    is_(ledger.usage, 116, 512, 83_404, 3403, total: 87_435, "the line counts once when it is complete")
    ledger.update(from: split)
    check(ledger.usage?.total == 87_435, "tokens: and not again")
    var cold = TokenLedger(format: .claude)
    cold.update(from: split)
    check(cold.usage == ledger.usage, "tokens: reading a grown file in one go gives the same as following it")

    // Rewritten shorter in place, then replaced by another file at the same path.
    _ = write("split.jsonl", claude("E", 1, 1, 1, 1, 30))
    ledger.update(from: split)
    is_(ledger.usage, 1, 1, 1, 1, total: 4, "a file that shrank is counted afresh")
    let longer = write("other.jsonl", claude("F", 2, 2, 2, 2, 31) + claude("G", 3, 3, 3, 3, 32) + claude("H", 1, 1, 1, 1, 33))
    _ = try? fm.replaceItemAt(split, withItemAt: longer)
    ledger.update(from: split)
    is_(ledger.usage, 6, 6, 6, 6, total: 24, "a longer file with another inode is counted afresh")

    // Usage that is not the session's own record: a tool result's, one quoted in text, an error notice with only zeros.
    let noise = write("noise.jsonl", user(0)
        + #"{"type":"user","timestamp":"\#(at(1))","toolUseResult":{"totalTokens":999,"usage":{"input_tokens":999,"output_tokens":999}},"message":{"role":"user","content":"x"}}"# + "\n"
        + #"{"type":"assistant","message":{"id":"q","content":[{"type":"text","text":"{\"usage\":{\"input_tokens\":999}}"}]}}"# + "\n"
        + "not json \"usage\"\n" + claude("Z", 0, 0, 0, 0, 2))
    var quiet = TokenLedger(format: .claude)
    quiet.update(from: noise)
    check(quiet.usage == nil, "tokens: no usage records means no data, not zero")
    append(claude("Y", 0, 7, 0, 0, 3), to: noise)
    quiet.update(from: noise)
    is_(quiet.usage, 0, 7, 0, 0, total: 7, "the first real record starts the count")

    // A line longer than one read (4 MB) that ends in a later one.
    let long = write("long.jsonl", claude("L1", 1, 1, 0, 0, 1) + #"{"type":"user","message":{"content":""# + String(repeating: "x", count: 9_000_000) + "\"}}\n" + claude("L2", 1, 1, 0, 0, 2))
    var wide = TokenLedger(format: .claude)
    wide.update(from: long)
    check(wide.usage?.total == 4, "tokens: lines longer than one read keep the count right")

    // Codex: each snapshot holds the total so far, cached is part of input, reasoning part of output.
    let meta = #"{"type":"session_meta","timestamp":"\#(at(0))","payload":{"type":"session_meta","cwd":"/tmp/p","model":"gpt-6"}}"# + "\n"
    let empty = #"{"type":"event_msg","timestamp":"\#(at(1))","payload":{"type":"token_count","info":null,"rate_limits":{}}}"# + "\n"
    let rollout = write("rollout.jsonl", meta + empty)
    var turns = TokenLedger(format: .codex)
    turns.update(from: rollout)
    check(turns.usage == nil, "tokens: a Codex event without totals is no data")
    append(codex(1000, 600, 50, 20, last: 1000, 5) + codex(3000, 2400, 120, 45, last: 2000, 9) + codex(3000, 2400, 120, 45, last: 2000, 10), to: rollout)
    turns.update(from: rollout)
    is_(turns.usage, 600, 120, 2400, 0, total: 3120, "Codex: the latest snapshot, not the sum")
    check(turns.usage?.points.map(\.total) == [0, 1050, 3120], "tokens: a repeated Codex snapshot adds no chart point")
    turns.update(from: rollout)
    check(turns.usage?.total == 3120, "tokens: scanning a rollout again adds nothing")
    let snap = codex(7000, 5000, 300, 100, last: 4000, 20, write: 500)
    append(String(snap.prefix(60)), to: rollout)
    turns.update(from: rollout)
    check(turns.usage?.total == 3120, "tokens: half a Codex snapshot waits")
    append(String(snap.dropFirst(60)), to: rollout)
    turns.update(from: rollout)
    is_(turns.usage, 1500, 300, 5000, 500, total: 7300, "Codex: growth moves to the new snapshot, cache writes are part of input too")
    let old = write("old-rollout.jsonl", meta + codex(100, 40, 10, 5, last: 100, 3, write: nil))
    var older = TokenLedger(format: .codex)
    older.update(from: old)
    is_(older.usage, 60, 10, 40, nil, total: 110, "Codex without cache writes leaves them unknown")

    // The time series stays small and keeps both ends.
    let many = write("many.jsonl", user(0) + (1...1000).map { claude("m\($0)", 1, 0, 0, 0, $0) }.joined())
    var busy = TokenLedger(format: .claude)
    busy.update(from: many)
    let points = busy.usage?.points ?? []
    check(busy.usage?.total == 1000 && points.count <= TokenUsage.maxPoints && points.count >= TokenUsage.maxPoints / 2, "tokens: chart points are capped, the count is not")
    check(points.first?.total == 0 && points.last?.total == 1000, "tokens: the chart keeps its first and newest point")
    check(zip(points, points.dropFirst()).allSatisfy { $0.time <= $1.time && $0.total < $1.total }, "tokens: chart points stay in order")

    scannerTokenTests(root.appendingPathComponent("home"), claude: claude, codex: codex, user: user, append: append)

    // In words.
    let shown: [(Int, String)] = [(0, "0"), (950, "950"), (1000, "1K"), (34_500, "34.5K"), (999_949, "999.9K"), (999_950, "1M"), (1_234_567, "1.2M"), (2_000_000_000, "2B")]
    for (n, text) in shown { check(TokenReadout.short(n) == text, "tokens: \(n) reads \(text), got \(TokenReadout.short(n))") }
    let none = TokenReadout(nil)
    check(none.total.short == "No token data" && none.total.exact == "No token data" && none.parts.isEmpty && none.chart == nil, "tokens: unknown reads No token data, without zeros or a chart")
    let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let words = TokenReadout(TokenUsage(input: 1200, output: 34_500, cacheRead: 1_200_000, cacheWrite: 300,
                                        points: [.init(time: start, total: 0), .init(time: start.addingTimeInterval(60), total: 1_236_000)]))
    check(words.total.short == "1.2M" && words.total.exact == 1_236_000.formatted(), "tokens: the total is short for the eye, exact for VoiceOver")
    check(words.parts.map(\.label) == ["Input", "Output", "Cache read", "Cache write"] && words.parts[1].spokenLabel == "Output tokens" && words.parts[1].exact == 34_500.formatted(), "tokens: the split has labels and exact numbers")
    check(words.chart?.contains(1_236_000.formatted()) == true, "tokens: the chart has a summary in words")
    check(TokenReadout(TokenUsage(input: 1, output: 1, cacheRead: 1)).parts.map(\.label) == ["Input", "Output", "Cache read"], "tokens: a part the harness does not record is left out")
    let curve = TokenCurve.place([.init(time: start, total: 0), .init(time: start.addingTimeInterval(30), total: 25), .init(time: start.addingTimeInterval(120), total: 100)], in: CGRect(x: 0, y: 0, width: 200, height: 40))
    check(curve == [CGPoint(x: 0, y: 40), CGPoint(x: 50, y: 30), CGPoint(x: 200, y: 0)], "tokens: the chart is scaled in time and total")
    let samples = AgentMonitor.demoSessions()
    check(samples.first { $0.title == "agentshade" }?.tokens?.total == 18_420 + 96_310 + 6_842_900 + 412_760, "tokens: sample agents have sample use")
    check(samples.contains { $0.tokens == nil }, "tokens: one sample agent has no token data")
}

/// The same through the scanner: which sessions get a count, and that it follows the files.
private func scannerTokenTests(_ home: URL, claude: (String, Int, Int, Int, Int, Int, String) -> String, codex: (Int, Int, Int, Int, Int, Int, Int?) -> String,
                               user: (Int) -> String, append: (String, URL) -> Void) {
    let fm = FileManager.default
    func write(_ path: String, _ text: String) -> URL {
        let url = home.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? text.write(to: url, atomically: false, encoding: .utf8)
        return url
    }
    let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
    let main = write(".claude/projects/-tmp-p/main.jsonl", user(0) + claude("A", 1, 2, 3, 4, 1, "text") + claude("A", 1, 2, 3, 4, 2, "tool_use"))
    let rollout = write(String(format: ".codex/sessions/%04d/%02d/%02d/rollout-t.jsonl", c.year!, c.month!, c.day!), codex(100, 60, 10, 5, 100, 1, 0))
    _ = write(".craft-agent/workspaces/w/sessions/s/session.jsonl", #"{"name":"Craft","model":"claude-opus-5-5","sdkSessionId":"sdk-1","tokenUsage":{"inputTokens":999,"outputTokens":999,"totalTokens":1998}}"# + "\n" + #"{"type":"user"}"# + "\n")
    _ = write(".claude/projects/-tmp-craft/sdk-1.jsonl", user(0) + claude("S", 10, 20, 30, 40, 1, "text"))
    _ = write(".gemini/tmp/proj/chats/chat.json", "{}")
    _ = write(".gemini/antigravity/brain/b/.system_generated/logs/transcript.jsonl", #"{"type":"PLANNER_RESPONSE","content":"done"}"# + "\n")

    let scanner = TranscriptScanner(root: home)
    func scan() -> [AgentSession] { scanner.scan(recent: 600, silence: 120) }
    func total(_ list: [AgentSession], _ h: AnyHarness) -> Int? { list.first { $0.harness == h }?.tokens?.total }
    let first = scan()
    check(first.count == 5, "tokens: the scanner sees all five sessions, got \(first.count)")
    check(total(first, .claudeCode) == 10 && total(first, .codex) == 110, "tokens: the scanner fills in Claude Code and Codex")
    check(total(first, .craftAgents) == 100, "tokens: a Craft session counts its Claude transcript once")
    for h in [AnyHarness.geminiCLI, .antigravity] {
        let s = first.first { $0.harness == h }
        check(s != nil && s?.tokens == nil && TokenReadout(s?.tokens).total.short == "No token data", "tokens: \(h.name) shows No token data")
    }
    let again = scan()
    check(again.map(\.tokens) == first.map(\.tokens), "tokens: a second scan changes no count")
    append(claude("B", 100, 0, 0, 0, 5, "text"), main)
    append(codex(300, 200, 40, 5, 200, 6, 0), rollout)
    let grown = scan()
    check(total(grown, .claudeCode) == 110 && total(grown, .codex) == 340, "tokens: the next scan picks up new use")
}
