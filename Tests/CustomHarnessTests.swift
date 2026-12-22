import Foundation

/// Harnesses of your own: made-up transcripts in a temporary home and in folders outside it.
@MainActor func customHarnessTests() {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("agentshade-tests-\(UUID().uuidString)")
    defer {
        try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: root.appendingPathComponent("locked").path)
        try? fm.removeItem(at: root)
    }
    let now = Date()
    func path(_ p: String) -> String { root.appendingPathComponent(p).path }
    func write(_ p: String, _ text: String, age: TimeInterval = 5) {
        let url = root.appendingPathComponent(p)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? text.write(to: url, atomically: true, encoding: .utf8)
        try? fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
    }
    func claude(_ model: String = "claude-opus-5-5", entrypoint: String = "cli") -> String {
        #"{"type":"user","entrypoint":"\#(entrypoint)","cwd":"/tmp/tide-tables","message":{"role":"user","content":"chart the tides"}}"# + "\n"
        + #"{"type":"assistant","requestId":"r1","timestamp":"2026-12-22T10:00:00.000Z","message":{"id":"m1","model":"\#(model)","role":"assistant","content":[{"type":"tool_use","id":"t1","name":"Bash","input":{}}],"usage":{"input_tokens":10,"output_tokens":20,"cache_read_input_tokens":30,"cache_creation_input_tokens":40}}}"# + "\n"
    }
    let codex = #"{"timestamp":"2026-12-22T10:00:00.000Z","type":"session_meta","payload":{"cwd":"/tmp/buoys"}}"# + "\n"
        + #"{"timestamp":"2026-12-22T10:00:01.000Z","type":"turn_context","payload":{"model":"gpt-5"}}"# + "\n"
        + #"{"timestamp":"2026-12-22T10:00:02.000Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":100,"cached_input_tokens":60,"output_tokens":10,"reasoning_output_tokens":5,"total_tokens":110}}}}"# + "\n"
    func own(_ folder: String, _ format: HarnessFormat = .claude, name: String = "Otter", on: Bool = true) -> CustomHarness {
        CustomHarness(name: name, symbol: .bolt, folder: path(folder), format: format, isOn: on)
    }
    func scan(_ custom: [CustomHarness], home: String = "home") -> [AgentSession] {
        TranscriptScanner(root: root.appendingPathComponent(home), aiderFolders: { [] }).scan(recent: 600, silence: 120, custom: custom, now: now)
    }

    // MARK: A folder outside the built-in ones

    write("otter/tides/one.jsonl", claude("mistral-large"))
    write("otter/tides/one/subagents/helper.jsonl", claude())
    write("rollouts/2026/12/22/rollout-a.jsonl", codex)
    let otter = own("otter"), heron = own("rollouts", .codex, name: "Heron")
    let found = scan([otter, heron])
    check(found.count == 2, "own: one session per transcript, helpers not on their own, got \(found.count)")
    let first = found.first { $0.harness == .custom(otter) }, second = found.first { $0.harness == .custom(heron) }
    check(first?.harness.name == "Otter" && first?.harness.symbol == "bolt.fill", "own: the session carries its harness's name and symbol")
    check(first?.model == .mistral && second?.model == .chatgpt, "own: model families classify as usual")
    check(first?.working == true && first?.activity != nil, "own: it is at work and says what on")
    check(first?.tokens?.total == 100, "own: Claude Code format has token counts, got \(String(describing: first?.tokens?.total))")
    check(second?.tokens?.total == 110, "own: Codex format has token counts, got \(String(describing: second?.tokens?.total))")

    // MARK: No session twice

    write("home/.claude/projects/-tmp-tides/two.jsonl", claude())
    write("home/.claude/projects/-tmp-tides/sdk-9.jsonl", claude(entrypoint: "sdk-ts"))
    write("home/.craft-agent/workspaces/w/sessions/s/session.jsonl", #"{"name":"Newsletter","model":"claude-opus-5-5","sdkSessionId":"sdk-9"}"# + "\n" + #"{"type":"user"}"# + "\n")
    let builtIn = scan([])
    check(builtIn.count == 2 && builtIn.contains { $0.harness == .claudeCode } && builtIn.contains { $0.harness == .craftAgents }, "own: without one, the built-in harnesses show both")
    try? fm.createSymbolicLink(atPath: path("link"), withDestinationPath: path("home/.claude/projects"))
    for folder in ["home/.claude/projects", "home/.claude/projects/-tmp-tides", "home/.claude", "link"] {
        let inside = own(folder)
        let list = scan([inside])
        check(Set(list.map(\.id)) == Set(builtIn.map(\.id)) && list.count == 2, "own: \(folder) shows no session twice, got \(list.count)")
        check(list.contains { $0.harness == .custom(inside) }, "own: \(folder) puts the Claude Code session under its name")
        check(list.contains { $0.harness == .craftAgents && $0.title == "Newsletter" }, "own: \(folder) leaves the Craft session to Craft Agents")
        check(list.first { $0.harness == .custom(inside) }?.tokens?.total == 100, "own: \(folder) keeps the token count")
    }
    check(scan([otter, own("otter/tides", name: "Twin")], home: "empty").count == 1, "own: two harnesses on one file show it once")

    // MARK: On, off and renamed

    let all = Set(Harness.allCases)
    var off = otter
    off.isOn = false
    check(AgentMonitor.shown(found, enabled: all, custom: [off, heron]).map(\.harness) == [.custom(heron)], "own: turned off, its sessions go")
    check(AgentMonitor.shown(found, enabled: all, custom: [heron]).count == 1, "own: removed, its sessions go at once")
    var renamed = otter
    renamed.name = "Sea Otter"
    check(AgentMonitor.shown(found, enabled: all, custom: [renamed, heron]).contains { $0.harness.name == "Sea Otter" }, "own: a new name shows at once")
    let inside = own("home/.claude/projects")
    check(AgentMonitor.shown(scan([inside]), enabled: all.subtracting([.claudeCode]), custom: [inside]).contains { $0.harness == .custom(inside) },
          "own: it shows even when the built-in harness of that format is off")

    // MARK: The ring

    let ring = AnyHarness.ring(sessions: found, disabled: [])
    check(ring == [.claudeCode, .codex, .craftAgents, .antigravity, .custom(heron), .custom(otter)], "own: the ring puts them last, by name")
    check(AnyHarness.ring(sessions: [], disabled: [.codex]) == [.claudeCode, .craftAgents, .antigravity], "own: the ring without any is as before")
    let targets = ExploreTargets.make(sessions: found, disabledHarnesses: [], groups: [])
    check(targets.contains { $0.id == "harness:\(AnyHarness.custom(otter).id)" && $0.label == "Harness Otter" }, "own: the keyboard reaches it when exploring")

    // MARK: Checking an entry

    func problem(_ h: CustomHarness, among: [CustomHarness] = []) -> HarnessProblem? { HarnessProblem.check(h, among: among) }
    write("notes/readme.txt", "nothing to see")
    write("strange/a.jsonl", #"{"hello":"world"}"# + "\n")
    write("locked/a.jsonl", claude())
    write("closed/a.jsonl", claude())
    try? fm.setAttributes([.posixPermissions: 0], ofItemAtPath: path("locked"))
    try? fm.setAttributes([.posixPermissions: 0], ofItemAtPath: path("closed/a.jsonl"))
    check(problem(otter) == nil && problem(heron) == nil, "own: folders with transcripts are fine")
    check(problem(own("otter", name: "  ")) == .noName, "own: a name is needed")
    check(problem(CustomHarness(name: "Otter")) == .noFolder, "own: a folder is needed")
    check(problem(own("nowhere")) == .missing, "own: a folder that does not exist")
    check(problem(own("notes/readme.txt")) == .missing, "own: a file is no folder")
    check(problem(own("locked")) == .unreadable, "own: a folder that cannot be read")
    check(problem(own("closed")) == .unreadable, "own: files that cannot be read")
    check(problem(own("notes")) == .nothingThere(.claude), "own: a folder without transcripts")
    check(problem(own("strange")) == .wrongFormat(.claude, looksLike: nil), "own: files in no known format")
    check(problem(own("otter", .codex)) == .wrongFormat(.codex, looksLike: .claude), "own: another format than the files have")
    check(problem(own("notes", .vibe)) == .nothingThere(.vibe) && problem(own("notes", .opencode)) == .nothingThere(.opencode), "own: the same for Vibe and opencode")
    check(problem(own("otter", name: "Twin"), among: [otter]) == .alreadyAdded("Otter"), "own: the same folder and format twice")
    check(problem(renamed, among: [otter]) == nil, "own: an entry is not its own twin")

    var list: [CustomHarness] = []
    check(list.save(own("nowhere")) == .missing && list.isEmpty, "own: nothing that cannot work is added")
    check(list.save(otter) == nil && list == [otter], "own: a good one is added")
    check(list.save(renamed) == nil && list.map(\.name) == ["Sea Otter"], "own: an edit replaces it")
    var broken = renamed
    broken.folder = path("nowhere")
    check(list.save(broken) == .missing && list == [renamed], "own: a bad edit changes nothing")

    // MARK: Saved settings

    var settings = ShadeSettings()
    settings.customHarnesses = [otter, off]
    settings.disabledHarnesses = [.codex]
    let data = try! JSONEncoder().encode(settings)
    check(ShadeSettings.decoded(from: data) == settings, "own: they survive saving and loading")
    var dict = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
    dict["customHarnesses"] = nil
    let old = ShadeSettings.decoded(from: try! JSONSerialization.data(withJSONObject: dict))
    check(old.customHarnesses.isEmpty && old.disabledHarnesses == [.codex], "own: settings from before have none and keep the rest")
    var entries = (try! JSONSerialization.jsonObject(with: data) as! [String: Any])["customHarnesses"] as! [[String: Any]]
    entries[1]["format"] = "from-the-future"
    dict["customHarnesses"] = entries
    let newer = ShadeSettings.decoded(from: try! JSONSerialization.data(withJSONObject: dict))
    check(newer.customHarnesses == [otter] && newer.disabledHarnesses == [.codex], "own: an entry in an unknown format is skipped, nothing else is lost")
}
