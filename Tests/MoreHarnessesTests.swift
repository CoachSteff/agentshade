import Foundation
import SQLite3

/// Cursor, opencode, Mistral Vibe and Aider: made-up sessions in a temporary root, in the shapes
/// cursor-agent 2026.12.15, opencode 1.19 and 2.6, Vibe 3.2 and Aider 0.86 write.
@MainActor func moreHarnessesTests() {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("agentshade-tests-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }
    let now = Date()
    let ms = { (age: TimeInterval) in Int((now.timeIntervalSince1970 - age) * 1000) }

    func touch(_ url: URL, _ age: TimeInterval) {
        try? fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
    }
    func write(_ path: String, _ text: String, age: TimeInterval) {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? text.write(to: url, atomically: true, encoding: .utf8)
        touch(url, age)
    }
    /// Runs SQL on a database; the connection comes back open, as the harness would hold it.
    func database(_ path: String, _ sql: String) -> OpaquePointer? {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var db: OpaquePointer?
        sqlite3_open(url.path, &db)
        check(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "fixture \(path): \(String(cString: sqlite3_errmsg(db)))")
        return db
    }
    func hex(_ text: String) -> String { text.utf8.map { String(format: "%02x", $0) }.joined() }
    func scan(_ folder: String, aider: [String] = []) -> [AgentSession] {
        TranscriptScanner(root: root.appendingPathComponent(folder), aiderFolders: { aider }).scan(recent: 600, silence: 120, now: now)
    }

    // MARK: Cursor

    func cursorStore(_ id: String, name: String, model: String?, extra: String = "", _ messages: [String]) {
        let workspace = "file:///tmp/tide-tables"
        // field 1 (a message id), field 26 (a time), field 9 (the workspace)
        let rootBlob = "0a02abcd" + "d0018827" + "4a" + String(format: "%02x", workspace.utf8.count) + hex(workspace)
        let meta = #"{"agentId":"\#(id)","latestRootBlobId":"root1","name":"\#(name)","mode":"default"\#(model.map { #","lastUsedModel":"\#($0)""# } ?? "")\#(extra)}"#
        let rows = messages.enumerated().map { "INSERT INTO blobs VALUES ('m\($0.offset)', CAST('\($0.element)' AS BLOB));" }.joined()
        sqlite3_close(database("cursor/.cursor/chats/0f0f/\(id)/store.db", """
            CREATE TABLE blobs (id TEXT PRIMARY KEY, data BLOB); CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
            \(rows) INSERT INTO blobs VALUES ('root1', x'\(rootBlob)'); INSERT INTO meta VALUES ('0', '\(hex(meta))');
            """))
    }
    let ask = #"{"role":"user","content":[{"type":"text","text":"<user_query>chart the tides</user_query>"}]}"#
    let call = #"{"role":"assistant","content":[{"type":"reasoning","text":"…","providerOptions":{"cursor":{"modelName":"claude-4.6-sonnet"}}},{"type":"tool-call","toolCallId":"t1","toolName":"Shell","args":{}}]}"#
    let answer = #"{"role":"tool","content":[{"type":"tool-result","toolCallId":"t1","toolName":"Shell","result":"ok"}]}"#
    let done = #"{"role":"assistant","content":[{"type":"text","text":"Charted."}]}"#
    cursorStore("busy", name: "Chart the tides", model: "composer-2.5", [ask, call])
    cursorStore("reading", name: "New Agent", model: "auto", [ask, call, answer])
    cursorStore("over", name: "New Agent", model: "gpt-5", [ask, call, answer, done])
    cursorStore("helper", name: "Helper", model: "gpt-5", extra: #","subagentInfo":{"parentAgentId":"busy"}"#, [ask, call])
    let line = { (role: String, blocks: String) in #"{"role":"\#(role)","message":{"content":[\#(blocks)]}}"# }
    let query = line("user", #"{"type":"text","text":"<user_query>\nrename the buoys\n</user_query>"}"#)
    let edit = line("assistant", #"{"type":"text","text":"ok"},{"type":"tool_use","name":"StrReplace","input":{}}"#)
    let transcripts = "cursor/.cursor/projects/tmp-buoys/agent-transcripts"
    write("\(transcripts)/app1/app1.jsonl", [query, edit].joined(separator: "\n") + "\n", age: 30)
    write("\(transcripts)/app2/app2.jsonl", [query, edit, line("assistant", #"{"type":"text","text":"Renamed."}"#)].joined(separator: "\n") + "\n", age: 30)
    write("\(transcripts)/busy/busy.jsonl", query + "\n", age: 5)
    sqlite3_close(database("cursor/.cursor/ai-tracking/ai-code-tracking.db", """
        CREATE TABLE ai_code_hashes (hash TEXT PRIMARY KEY, conversationId TEXT, createdAt INTEGER NOT NULL, model TEXT);
        CREATE TABLE conversation_summaries (conversationId TEXT PRIMARY KEY, title TEXT, model TEXT);
        INSERT INTO ai_code_hashes VALUES ('h1', 'app1', \(ms(60)), 'gemini-3-pro');
        INSERT INTO conversation_summaries VALUES ('app2', 'Buoy names', 'opus-4.6');
        """))
    let cursor = scan("cursor")
    func inCursor(_ id: String) -> AgentSession? { cursor.first { $0.id.contains("/\(id)/") } }
    check(cursor.count == 5 && cursor.allSatisfy { $0.harness == .cursor }, "Cursor: a chat with a database and a transcript shows once, a helper not at all (\(cursor.count))")
    check(inCursor("busy")?.title == "Chart the tides" && inCursor("busy")?.modelName == "composer-2.5", "Cursor chat has its name and model")
    check(inCursor("busy")?.working == true && inCursor("busy")?.activity == "running commands", "Cursor chat with a pending tool is working")
    check(inCursor("busy")?.cwd == "/tmp/tide-tables", "Cursor chat has its workspace")
    check(inCursor("reading")?.title == "tide-tables" && inCursor("reading")?.working == true, "unnamed Cursor chat takes its folder's name; a tool answer keeps it working")
    check(inCursor("reading")?.modelName == "claude-4.6-sonnet", "Cursor's auto gives way to the name of the model that answered")
    check(inCursor("reading")?.model == .claude, "Cursor's auto shows the model that answered")
    check(inCursor("over")?.ended == true && inCursor("over")?.working == false && inCursor("over")?.activity == nil, "Cursor reply without a tool ends the turn")
    check(inCursor("app1")?.title == "rename the buoys" && inCursor("app1")?.activity == "editing" && inCursor("app1")?.working == true, "Cursor app transcript has title and activity")
    check(inCursor("app1")?.model == .gemini, "Cursor app transcript finds its model in the code tracking")
    check(inCursor("app2")?.title == "Buoy names" && inCursor("app2")?.model == .claude && inCursor("app2")?.working == false, "Cursor app summary gives title and model; a finished turn is done")

    // MARK: opencode 2

    let state = { (status: String) in #"{"type":"tool","name":"shell","state":{"status":"\#(status)"}}"# }
    let two = database("oc2/.local/share/opencode/opencode.db", """
        PRAGMA journal_mode = WAL;
        CREATE TABLE session (id TEXT);
        CREATE TABLE session_v2 (id TEXT PRIMARY KEY, parent_id TEXT, directory TEXT, title TEXT, model TEXT, time_updated INTEGER, time_busy INTEGER, time_idle INTEGER, time_archived INTEGER);
        CREATE TABLE session_message (id TEXT PRIMARY KEY, session_id TEXT, type TEXT, seq INTEGER, time_updated INTEGER, data TEXT);
        CREATE TABLE session_part (message_id TEXT, session_id TEXT, ordinal INTEGER, type TEXT, time_updated INTEGER, data TEXT);
        INSERT INTO session_v2 VALUES ('ses_a', NULL, '/tmp/lighthouse', NULL, NULL, \(ms(400)), \(ms(400)), NULL, NULL);
        INSERT INTO session_v2 VALUES ('ses_b', NULL, '/tmp/lighthouse', 'Paint it red', '{"id":"gpt-5","providerID":"opencode"}', \(ms(20)), \(ms(90)), \(ms(20)), NULL);
        INSERT INTO session_v2 VALUES ('ses_c', 'ses_a', '/tmp/lighthouse', 'Helper', NULL, \(ms(10)), \(ms(10)), NULL, NULL);
        INSERT INTO session_message VALUES ('msg_1', 'ses_a', 'assistant', 2, \(ms(390)), '{"model":{"id":"claude-sonnet-4-5","providerID":"anthropic"}}');
        INSERT INTO session_part VALUES ('msg_1', 'ses_a', 0, 'tool', \(ms(390)), '\(state("running"))');
        """)
    let oc2 = scan("oc2")
    func inTwo(_ id: String) -> AgentSession? { oc2.first { $0.id.hasSuffix("#\(id)") } }
    check(fm.fileExists(atPath: root.appendingPathComponent("oc2/.local/share/opencode/opencode.db-wal").path), "the opencode fixture is still in its write-ahead log")
    check(oc2.count == 2, "opencode 2 lists sessions, not helpers (\(oc2.count))")
    check(inTwo("ses_a")?.title == "lighthouse" && inTwo("ses_a")?.modelName == "claude-sonnet-4-5" && inTwo("ses_a")?.model == .claude, "opencode 2 session has title and model")
    check(inTwo("ses_a")?.working == true && inTwo("ses_a")?.activity == "running commands" && inTwo("ses_a")?.cwd == "/tmp/lighthouse", "opencode 2 session at work has its activity and folder")
    check(abs((inTwo("ses_a")?.lastWrite.timeIntervalSince(now) ?? 0) + 10) < 1, "a helper's writes count for the session that started it")
    check(inTwo("ses_b")?.title == "Paint it red" && inTwo("ses_b")?.model == .chatgpt && inTwo("ses_b")?.ended == true, "idle opencode 2 session is done")
    check(inTwo("ses_a")?.transcript.hasSuffix("opencode.db") == true, "opencode's transcript is its database")
    // The owner can write while and after it is read, and nothing is left behind.
    check(sqlite3_exec(two, "BEGIN EXCLUSIVE", nil, nil, nil) == SQLITE_OK, "opencode can lock its database after a scan")
    check(scan("oc2").count == 2, "a locked database is still read")
    sqlite3_exec(two, "COMMIT", nil, nil, nil)
    sqlite3_close(two)
    check((try? fm.contentsOfDirectory(atPath: fm.temporaryDirectory.path))?.contains { $0.hasPrefix("agentshade-db-") } == false, "database copies are removed")

    // MARK: opencode 1

    let reply = { (rest: String) in #"{"role":"assistant","modelID":"devstral-small","providerID":"mistral"\#(rest)}"# }
    let bash = { (status: String) in #"{"type":"tool","tool":"bash","state":{"status":"\#(status)"}}"# }
    sqlite3_close(database("oc1/.local/share/opencode/opencode.db", """
        CREATE TABLE session (id TEXT PRIMARY KEY, parent_id TEXT, directory TEXT, title TEXT, time_updated INTEGER, time_archived INTEGER);
        CREATE TABLE message (id TEXT PRIMARY KEY, session_id TEXT, time_created INTEGER, time_updated INTEGER, data TEXT);
        CREATE TABLE part (id TEXT PRIMARY KEY, message_id TEXT, session_id TEXT, time_updated INTEGER, data TEXT);
        INSERT INTO session VALUES ('ses_a', NULL, '/tmp/windmill', 'New session - 2026-12-22T21:20:27.685Z', \(ms(40)), NULL);
        INSERT INTO session VALUES ('ses_b', NULL, '/tmp/windmill', 'Oil the sails', \(ms(20)), NULL);
        INSERT INTO session VALUES ('ses_c', NULL, '/tmp/windmill', 'Stopped', \(ms(20)), NULL);
        INSERT INTO message VALUES ('msg_1', 'ses_a', 1, \(ms(40)), '{"role":"user"}'), ('msg_2', 'ses_a', 2, \(ms(40)), '\(reply(#","time":{"created":1}"#))');
        INSERT INTO message VALUES ('msg_3', 'ses_b', 3, \(ms(20)), '\(reply(#","time":{"created":1,"completed":2},"finish":"stop"}"#.dropLast().description))');
        INSERT INTO message VALUES ('msg_4', 'ses_c', 4, \(ms(20)), '\(reply(#","time":{"created":1},"error":{"name":"MessageAbortedError"}"#))');
        INSERT INTO part VALUES ('prt_1', 'msg_2', 'ses_a', \(ms(30)), '\(bash("running"))');
        INSERT INTO part VALUES ('prt_2', 'msg_3', 'ses_b', \(ms(20)), '\(bash("completed"))');
        """))
    let oc1 = scan("oc1")
    func inOne(_ id: String) -> AgentSession? { oc1.first { $0.id.hasSuffix("#\(id)") } }
    check(inOne("ses_a")?.title == "windmill" && inOne("ses_a")?.model == .mistral && inOne("ses_a")?.activity == "running commands" && inOne("ses_a")?.working == true, "opencode 1 session at work")
    check(inOne("ses_b")?.title == "Oil the sails" && inOne("ses_b")?.ended == true, "opencode 1 session that finished")
    check(inOne("ses_c")?.ended == true, "opencode 1 session you stopped is done")

    // MARK: Mistral Vibe

    func vibe(_ id: String, status: String, title: String = "null", parent: String = "null", alias: String = "mistral-large-4-0", name: String = "mistral-large-4-0", age: TimeInterval) {
        let folder = "vibe/.vibe/logs/session/unified/\(id)"
        write("\(folder)/journal/0000000000000001.jsonl", #"{"type":"projection_delta","payload":{"delta":[{"op":"append_entry","entry":{"type":"effect","detail":{"kind":"tool","toolName":"file_system.bash"}}}]}}"# + "\n", age: age)
        write("\(folder)/journal/0000000000000021.jsonl", "", age: age)
        write("\(folder)/meta.json", #"{"session_id":"\#(id)","config":{"active_model":"\#(alias)","model_name":"\#(name)"}}"#, age: age)
        write("\(folder)/listing-summary.json", #"{"summary_version":1,"entry":{"session":{"id":"\#(id)","parentSessionId":\#(parent),"title":\#(title),"preview":"grind","status":{"type":"\#(status)"}},"metadata":{"cwd":"/tmp/millstone","active_model":"\#(alias)"}}}"#, age: age)
    }
    vibe("busy", status: "running", age: 400)
    vibe("over", status: "idle", title: #""Grind the flour""#, age: 20)
    vibe("local", status: "running", alias: "local", name: "devstral", age: 5)
    vibe("helper", status: "running", parent: #""busy""#, age: 5)
    let vibes = scan("vibe")
    func inVibe(_ id: String) -> AgentSession? { vibes.first { $0.id.contains("/\(id)/") } }
    check(vibes.count == 3 && vibes.allSatisfy { $0.harness == .mistralVibe }, "Vibe lists sessions, not helpers (\(vibes.count))")
    check(inVibe("busy")?.title == "millstone" && inVibe("busy")?.model == .mistral && inVibe("busy")?.cwd == "/tmp/millstone", "Vibe session has title, model and folder")
    check(inVibe("busy")?.working == true && inVibe("busy")?.activity == "running commands", "a running Vibe step may be silent for minutes")
    check(inVibe("over")?.title == "Grind the flour" && inVibe("over")?.ended == true && inVibe("over")?.activity == nil, "idle Vibe session is done")
    check(inVibe("local")?.model == .local, "Vibe's local model counts as local")

    // MARK: The same files as a harness of your own

    for (format, home, folders) in [(HarnessFormat.vibe, "vibe", [".vibe", ".vibe/logs/session/unified"]), (.opencode, "oc2", [".local/share/opencode"])] {
        for folder in folders {
            let own = CustomHarness(name: "Otter", folder: root.appendingPathComponent("\(home)/\(folder)").path, format: format)
            check(HarnessProblem.check(own, among: []) == nil, "own: \(folder) is a \(format.name) folder")
            for at in [home, "nobody"] {
                let list = TranscriptScanner(root: root.appendingPathComponent(at), aiderFolders: { [] }).scan(recent: 600, silence: 120, custom: [own], now: now)
                check(list.count == scan(home).count && list.allSatisfy { $0.harness == .custom(own) }, "own: \(folder) shows each \(format.name) session once from \(at) (\(list.count))")
            }
        }
    }

    // MARK: Aider

    let start = "\n# aider chat started at 2026-12-22 22:21:02\n\n> Aider v0.86.2  \n"
    func aider(_ folder: String, _ text: String, age: TimeInterval) { write("aider/\(folder)/.aider.chat.history.md", text, age: age) }
    let used = "\nAll done.\n\n> Tokens: 640 sent, 3 received.  \n"
    aider("src/harbour", start + "> Main model: openrouter/anthropic/claude-sonnet-4.5 with diff edit format  \n> Weak model: gpt-5-mini  \n\n#### Paint it blue  \n", age: 300)
    aider("src/pier", start + "> Model: openai/devstral-small with whole edit format  \n\n#### Mend the pier  \n" + used + "> Applied edit to a.py  \n\n#### /add b.py  \n", age: 20)
    aider("src/quay", start + "> Model: o3 with diff edit format  \n\n#### /ask why?  \n" + used + "\n#### /ask and now?  \n", age: 20)
    aider("src/dock", start + "> Model: o3 with architect edit format  \n\n#### Plan it  \n" + used + "> Edit the files? (Y)es/(N)o [Yes]: y  \n", age: 20)
    aider("src/buoy", start + "> Model: o3 with diff edit format  \n\n#### Try  \n> litellm.AuthenticationError: no key  \n", age: 300)
    aider("Documents/private", start + "\n#### Hi  \n", age: 5)
    aider("src/unknown", start + "\n#### Hi  \n", age: 5)
    let at = { (f: String) in root.appendingPathComponent("aider/\(f)").path }
    let running = ["src/harbour/deep/inside", "src/pier", "src/quay", "src/dock", "src/buoy", "Documents/private", "src/none"].map(at)
    check(scan("aider", aider: running).isEmpty, "Aider is left alone until ~/.aider shows it is here")
    write("aider/.aider/installs.json", "{}", age: 5)
    // Another harness worked in src/unknown.
    let all = scan("aider", aider: running)
    func inAider(_ f: String) -> AgentSession? { all.first { $0.cwd == at(f) } }
    check(all.count == 5 && inAider("Documents/private") == nil, "Aider: known folders only, and none that macOS guards (\(all.count))")
    check(inAider("src/harbour")?.title == "harbour" && inAider("src/harbour")?.modelName == "openrouter/anthropic/claude-sonnet-4.5" && inAider("src/harbour")?.model == .claude, "Aider session has title and model, also from a subfolder")
    check(inAider("src/harbour")?.working == true && inAider("src/harbour")?.activity == "editing", "Aider waiting for a long answer is working")
    check(inAider("src/pier")?.ended == true && inAider("src/pier")?.model == .mistral, "Aider's token report ends the turn; /add does not start one")
    check(inAider("src/quay")?.working == true && inAider("src/quay")?.activity == "answering", "Aider's /ask answers")
    check(inAider("src/dock")?.working == true, "Aider's architect hands over to the editor")
    check(inAider("src/buoy")?.working == false, "a failed Aider call does not count for long")
    write("aider/.claude/projects/-tmp-x/s.jsonl", #"{"type":"user","cwd":"\#(at("src/unknown"))","message":{"content":"hi"}}"# + "\n", age: 5)
    check(scan("aider").contains { $0.harness == .aider && $0.cwd == at("src/unknown") }, "Aider is found where another harness worked")
    check(AiderProcesses.isAider("/opt/homebrew/bin/aider") && !AiderProcesses.isAider("/tmp/aider/main.py"), "an Aider process is known by its command")

    // MARK: Model names

    for (name, family) in [("openai/gpt-5", ModelFamily.chatgpt), ("opencode/gpt-5-nano", .chatgpt), ("github-copilot/o3-mini", .chatgpt), ("chatgpt-4o-latest", .chatgpt),
                           ("openai/devstral-small", .mistral), ("openai/some-model", .chatgpt), ("anthropic/claude-sonnet-4.5", .claude), ("sonnet-4.5", .claude),
                           ("claude-4.6-sonnet", .claude), ("google/gemini-3-pro", .gemini), ("mistral-large-4-0", .mistral), ("ministral-8b", .mistral), ("open-mixtral-8x22b", .mistral),
                           ("ollama/mistral-small", .local), ("ollama_chat/gpt-oss", .local), ("lm_studio/devstral", .local), ("lmstudio/devstral", .local),
                           ("openrouter/mistralai/devstral-2:free", .mistral), ("openrouter/x-ai/grok-4:free", .other),
                           ("composer-1", .other), ("composer-2.5", .other), ("auto", .other), ("opencode/big-pickle", .other)] {
        check(ModelFamily.classify(name) == family, "\(name) is \(family.name), not \(ModelFamily.classify(name).name)")
    }
    check(ModelFamily.classify("devstral", connection: "ollama") == .local, "opencode's ollama provider is local")

    // MARK: Which harnesses are listed

    let home = root.appendingPathComponent("list")
    let always: [Harness] = [.claudeCode, .codex, .craftAgents, .antigravity, .geminiCLI, .yab, .agentSDK]
    let list = HarnessList(root: home)
    check(list.listed == always && list.result == nil, "without their folders the four are not offered")
    list.check()
    check(list.listed == always && list.result == "No new harnesses found.", "a check that finds nothing says so")
    write("list/.cursor/mcp.json", "{}", age: 0)
    list.check()
    check(!list.listed.contains(.cursor), "a .cursor folder another tool made does not count")
    for (harness, folder) in [(Harness.cursor, ".cursor/projects"), (.opencode, ".local/share/opencode"), (.mistralVibe, ".vibe"), (.aider, ".aider")] {
        try? fm.createDirectory(at: home.appendingPathComponent(folder), withIntermediateDirectories: true)
        check(!list.listed.contains(harness), "\(harness.name) waits for the check")
        list.check()
        check(list.listed.contains(harness) && list.result == "Found \(harness.name).", "\(harness.name) is found by its folder")
        check(!harness.name.isEmpty && !harness.symbol.isEmpty && !harness.source.isEmpty, "\(harness.name) has a name, symbol and source")
    }
    var settings = ShadeSettings()
    settings.disabledHarnesses = [.codex, .cursor]
    let before = settings
    list.check()
    check(list.listed == Harness.allCases && list.result == "No new harnesses found.", "checking again adds nothing twice")
    check(settings == before && list.listed.contains(.cursor), "a check leaves what you turned off alone, and still lists it")
    check(HarnessList(root: home).listed == Harness.allCases, "a restart lists the same harnesses")
}
