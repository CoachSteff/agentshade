import Foundation

/// A session as read from a database, before the clock decides whether it is still working.
struct DatabaseSession {
    var id: String
    var title: String?
    var cwd: String?
    var model = ""
    var provider: String?
    var activity: String?
    var lastWrite: Date
    var ended = false
    var pending = false
}

/// Cursor, opencode, Mistral Vibe and Aider, beside the harnesses in Agents.swift.
extension TranscriptScanner {
    /// The tool names of these four, in the words the others use.
    private func activity(_ tool: String) -> String {
        // Vibe writes "file_system.bash".
        let name = tool.split(separator: ".").last.map(String.init) ?? tool
        switch name {
        case "bash", "Shell", "shell": return friendlyTool("Bash")
        case "read", "read_file", "ReadFile": return friendlyTool("Read")
        case "edit", "write", "patch", "multiedit", "StrReplace", "search_replace", "write_file", "Delete", "EditNotebook": return friendlyTool("Edit")
        case "glob", "list", "LS", "SemanticSearch", "codebase_search": return friendlyTool("Grep")
        case "webfetch", "websearch", "web_fetch": return friendlyTool("WebFetch")
        case "task", "subagent": return friendlyTool("Task")
        default: return friendlyTool(name)
        }
    }

    private func cutoff(_ recent: TimeInterval, _ now: Date) -> Date { now.addingTimeInterval(-max(recent, Self.pendingGrace)) }

    private func json(_ text: String?) -> [String: Any]? {
        text.flatMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any] }
    }

    private func fromDatabase(_ url: URL, _ changed: Date, _ read: (DatabaseCopy) -> [DatabaseSession]) -> [DatabaseSession] {
        if let (seen, list) = databaseCache[url.path], seen == changed { return list }
        // An unreadable moment (a checkpoint halfway through the copy) keeps what the last one showed.
        guard let db = DatabaseCopy(of: url) else { return databaseCache[url.path]?.1 ?? [] }
        let list = read(db)
        databaseCache[url.path] = (changed, list)
        return list
    }

    private func session(_ s: DatabaseSession, _ harness: AnyHarness, silence: TimeInterval, now: Date) -> AgentSession {
        AgentSession(id: s.id, harness: harness, model: .classify(s.model, connection: s.provider), modelName: s.model,
                     title: s.title ?? project(s.cwd) ?? harness.name, activity: s.ended ? nil : s.activity, lastWrite: s.lastWrite,
                     working: isWorking(s.lastWrite, ended: s.ended, now: now, quiet: silence, pending: s.pending), ended: s.ended, cwd: s.cwd)
    }

    // MARK: Cursor

    /// The `cursor-agent` CLI keeps one database per chat, written as it works. The app writes agent transcripts
    /// per project instead; a chat with both shows once, from its database.
    func cursorSessions(recent: TimeInterval, silence: TimeInterval, now: Date) -> [AgentSession] {
        var out: [AgentSession] = []
        var seen: Set<String> = []
        // The database file itself stands still while its write-ahead log grows, so take them all and look at both dates.
        for (url, _) in files(in: home.appendingPathComponent(".cursor/chats"), depthPattern: ["*", "*", "store.db"], newerThan: .distantPast) {
            guard let changed = DatabaseCopy.changed(url), changed > cutoff(recent, now) else { continue }
            seen.insert(url.deletingLastPathComponent().lastPathComponent)
            out += fromDatabase(url, changed) { parseCursorStore($0, url, changed) }.map { session($0, .cursor, silence: silence, now: now) }
        }
        for (url, mtime) in files(in: home.appendingPathComponent(".cursor/projects"), depthPattern: ["*", "agent-transcripts", "*", "*.jsonl"], newerThan: cutoff(recent, now)) {
            let id = url.deletingPathExtension().lastPathComponent
            if seen.contains(id) { continue }
            var p = parsed(url, mtime) { parseCursorTranscript($0, id) }
            // A reply without tools can be a remark halfway through a turn, as with Antigravity.
            if p.ended && now.timeIntervalSince(mtime) < 10 { p.ended = false }
            out.append(session(DatabaseSession(id: url.path, title: p.title, model: p.model, activity: p.activity, lastWrite: mtime,
                                               ended: p.ended, pending: p.pending), .cursor, silence: silence, now: now))
        }
        return out
    }

    /// `meta` holds one row of hex-encoded JSON (name, model, the root blob); `blobs` holds the messages as JSON
    /// and the conversation roots as protobuf.
    private func parseCursorStore(_ db: DatabaseCopy, _ url: URL, _ changed: Date) -> [DatabaseSession] {
        guard let hex = db.rows("SELECT value FROM meta WHERE key = '0'")?.first?.first ?? nil,
              let bytes = Self.bytes(hex: hex), let meta = json(String(decoding: bytes, as: UTF8.self)),
              // A helper's chat counts through the one that started it.
              !(meta["subagentInfo"] is [String: Any]) else { return [] }
        var s = DatabaseSession(id: url.path, lastWrite: changed)
        s.model = meta["lastUsedModel"] as? String ?? ""
        if let name = meta["name"] as? String, !name.isEmpty, name != "New Agent" { s.title = name }
        if let root = meta["latestRootBlobId"] as? String,
           let data = db.rows("SELECT hex(data) FROM blobs WHERE id = ?", [root])?.first?.first ?? nil {
            s.cwd = Self.bytes(hex: data).flatMap(Self.workspace(inRoot:))
        }
        var newest = true
        for row in db.rows("SELECT CAST(data AS TEXT) FROM blobs WHERE substr(data, 1, 1) = CAST('{' AS BLOB) ORDER BY rowid DESC LIMIT 60") ?? [] {
            guard let message = json(row[0]), let role = message["role"] as? String, role != "system" else { continue }
            let blocks = message["content"] as? [[String: Any]] ?? []
            let tool = blocks.last { $0["type"] as? String == "tool-call" }?["toolName"] as? String
            if role == "assistant" && blocks.isEmpty { continue }
            if newest {
                s.pending = tool != nil
                s.ended = role == "assistant" && tool == nil
                newest = false
            }
            if s.activity == nil { s.activity = tool.map(activity) }
            if ["", "auto", "default"].contains(s.model), let used = lastValue("modelName", in: row[0] ?? "") { s.model = used }
            if s.activity != nil && !s.model.isEmpty { break }
        }
        return newest ? [] : [s]
    }

    private static func bytes(hex: String) -> [UInt8]? {
        let digits = Array(hex.utf8)
        guard digits.count.isMultiple(of: 2) else { return nil }
        var out: [UInt8] = []
        out.reserveCapacity(digits.count / 2)
        for i in stride(from: 0, to: digits.count, by: 2) {
            guard let b = UInt8(String(decoding: digits[i...i + 1], as: UTF8.self), radix: 16) else { return nil }
            out.append(b)
        }
        return out
    }

    /// Field 9 of the conversation root is the workspace, as a file URL.
    private static func workspace(inRoot data: [UInt8]) -> String? {
        var i = 0
        func varint() -> Int? {
            var value = 0, shift = 0
            while i < data.count, shift < 56 {
                let b = data[i]; i += 1
                value |= Int(b & 0x7f) << shift
                if b & 0x80 == 0 { return value }
                shift += 7
            }
            return nil
        }
        while i < data.count, let key = varint() {
            switch key & 7 {
            case 0: if varint() == nil { return nil }
            case 1: i += 8
            case 5: i += 4
            case 2:
                guard let n = varint(), n <= data.count - i else { return nil }
                if key >> 3 == 9, let url = URL(string: String(decoding: data[i..<i + n], as: UTF8.self)), url.isFileURL { return url.path }
                i += n
            default: return nil
            }
        }
        return nil
    }

    private func parseCursorTranscript(_ url: URL, _ id: String) -> Parsed {
        var p = Parsed()
        for (i, obj) in lastLines(tail(url), 40).enumerated() {
            let blocks = (obj["message"] as? [String: Any])?["content"] as? [[String: Any]] ?? []
            let tool = blocks.last { $0["type"] as? String == "tool_use" }?["name"] as? String
            if i == 0 {
                p.pending = tool != nil
                p.ended = obj["role"] as? String == "assistant" && tool == nil
            }
            if let tool { p.activity = activity(tool); break }
        }
        // The transcript never names the model; the app's own code tracking does.
        let tracking = home.appendingPathComponent(".cursor/ai-tracking/ai-code-tracking.db")
        if fm.fileExists(atPath: tracking.path), let db = DatabaseCopy(of: tracking) {
            let day = String(Int((Date().timeIntervalSince1970 - 86_400) * 1000))
            p.model = (db.rows("SELECT model FROM conversation_summaries WHERE conversationId = ? AND model <> ''", [id])?.first?.first
                ?? db.rows("SELECT model FROM ai_code_hashes WHERE createdAt > CAST(? AS INTEGER) AND conversationId = ? AND model <> '' ORDER BY createdAt DESC LIMIT 1", [day, id])?.first?.first
                ?? nil) ?? ""
            p.title = (db.rows("SELECT title FROM conversation_summaries WHERE conversationId = ? AND title <> ''", [id])?.first?.first ?? nil)
        }
        if p.title == nil, let first = head(url).split(separator: "\n").first,
           let blocks = (json(String(first))?["message"] as? [String: Any])?["content"] as? [[String: Any]],
           let text = blocks.compactMap({ $0["text"] as? String }).first {
            let query = text.components(separatedBy: "<user_query>").dropFirst().first?.components(separatedBy: "</user_query>").first ?? text
            let line = query.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n").first.map(String.init) ?? ""
            if !line.isEmpty { p.title = String(line.prefix(48)) }
        }
        return p
    }

    // MARK: opencode

    /// One database for every session. Version 2 keeps them in `session_v2`, version 1 in `session`.
    func opencodeSessions(in folder: URL? = nil, recent: TimeInterval, silence: TimeInterval, now: Date) -> [AgentSession] {
        let url = (folder ?? home.appendingPathComponent(".local/share/opencode")).appendingPathComponent("opencode.db")
        guard let changed = DatabaseCopy.changed(url), changed > cutoff(recent, now) else { return [] }
        let since = String(Int((now.timeIntervalSince1970 - 86_400) * 1000))
        return fromDatabase(url, changed) { db in
            let two = db.rows("SELECT 1 FROM sqlite_master WHERE name = 'session_v2'")?.isEmpty == false
            return two ? parseOpencode2(db, url, since) : parseOpencode1(db, url, since)
        }
        .filter { $0.lastWrite > cutoff(recent, now) }
        .map { session($0, .opencode, silence: silence, now: now) }
    }

    /// Helpers (`parent_id`) count through the session that started them.
    private func opencodeList(_ table: String) -> String {
        """
        SELECT s.id, s.title, s.directory,
               max(s.time_updated, coalesce((SELECT max(c.time_updated) FROM \(table) c WHERE c.parent_id = s.id), 0))
        """
    }

    private func opencodeSession(_ row: [String?], _ url: URL) -> DatabaseSession {
        var s = DatabaseSession(id: "\(url.path)#\(row[0] ?? "")", cwd: row[2], lastWrite: date(row[3]))
        // Until it has a name of its own, a session is called "New session - <date>".
        if let title = row[1], !title.isEmpty, !title.hasPrefix("New session - ") { s.title = title }
        return s
    }

    private func date(_ milliseconds: String?) -> Date { Date(timeIntervalSince1970: (Double(milliseconds ?? "") ?? 0) / 1000) }

    private func parseOpencode2(_ db: DatabaseCopy, _ url: URL, _ since: String) -> [DatabaseSession] {
        let list = db.rows(opencodeList("session_v2") + """
            , coalesce(s.time_busy > coalesce(s.time_idle, -1), 0), json_extract(s.model, '$.id'), json_extract(s.model, '$.providerID')
            FROM session_v2 s WHERE s.parent_id IS NULL AND s.time_archived IS NULL AND s.time_updated > CAST(? AS INTEGER)
            ORDER BY s.time_updated DESC LIMIT 30
            """, [since]) ?? []
        return list.map { row in
            var s = opencodeSession(row, url)
            let id = row[0] ?? ""
            s.ended = row[4] != "1"
            let last = db.rows("SELECT json_extract(data, '$.model.id'), json_extract(data, '$.model.providerID'), time_updated FROM session_message WHERE session_id = ? AND type = 'assistant' ORDER BY seq DESC LIMIT 1", [id])?.first
            s.model = last?[0] ?? row[5] ?? ""
            s.provider = last?[1] ?? row[6]
            let part = db.rows("SELECT json_extract(data, '$.name'), json_extract(data, '$.state.status'), time_updated FROM session_part WHERE session_id = ? AND type = 'tool' ORDER BY message_id DESC, ordinal DESC LIMIT 1", [id])?.first
            s.activity = (part?[0] ?? nil).map(activity)
            s.pending = ["streaming", "running"].contains(part?[1] ?? "")
            s.lastWrite = max(s.lastWrite, date(last?[2]), date(part?[2]))
            return s
        }
    }

    private func parseOpencode1(_ db: DatabaseCopy, _ url: URL, _ since: String) -> [DatabaseSession] {
        let list = db.rows(opencodeList("session") + """
             FROM session s WHERE s.parent_id IS NULL AND s.time_archived IS NULL AND s.time_updated > CAST(? AS INTEGER)
            ORDER BY s.time_updated DESC LIMIT 30
            """, [since]) ?? []
        return list.map { row in
            var s = opencodeSession(row, url)
            let messages = db.rows("""
                SELECT id, json_extract(data, '$.role'), json_extract(data, '$.time.completed'), json_extract(data, '$.finish'),
                       json_extract(data, '$.error') IS NOT NULL, json_extract(data, '$.modelID'), json_extract(data, '$.providerID'), time_updated
                FROM message WHERE session_id = ? ORDER BY time_created DESC, id DESC LIMIT 5
                """, [row[0] ?? ""]) ?? []
            if let last = messages.first {
                s.ended = last[1] == "assistant" && (last[4] == "1" || last[2] != nil && last[3] != "tool-calls")
                s.lastWrite = max(s.lastWrite, date(last[7]))
            }
            if let reply = messages.first(where: { $0[5] != nil }) { s.model = reply[5] ?? ""; s.provider = reply[6] }
            for message in messages {
                guard let part = db.rows("SELECT json_extract(data, '$.tool'), json_extract(data, '$.state.status'), time_updated FROM part WHERE message_id = ? AND json_extract(data, '$.type') = 'tool' ORDER BY id DESC LIMIT 1", [message[0] ?? ""])?.first else { continue }
                s.activity = part[0].map(activity)
                s.pending = ["pending", "running"].contains(part[1] ?? "")
                s.lastWrite = max(s.lastWrite, date(part[2]))
                break
            }
            return s
        }
    }

    // MARK: Mistral Vibe

    /// Vibe keeps a folder per session: a summary it rewrites at every step, and a journal of the steps themselves.
    func vibeSessions(in folder: URL? = nil, recent: TimeInterval, silence: TimeInterval, now: Date) -> [AgentSession] {
        files(in: folder ?? home.appendingPathComponent(".vibe/logs/session/unified"), depthPattern: ["*", "listing-summary.json"], newerThan: cutoff(recent, now)).compactMap { url, mtime in
            let p = parsed(url, mtime) { parseVibe($0) }
            guard p.entrypoint == nil else { return nil }
            return AgentSession(id: url.path, harness: .mistralVibe, model: .classify(p.model, connection: p.connection), modelName: p.model,
                                title: p.title ?? "Mistral Vibe", activity: p.activity, lastWrite: mtime,
                                working: isWorking(mtime, ended: p.ended, now: now, quiet: silence, pending: p.pending), ended: p.ended, cwd: p.cwd)
        }
    }

    private func parseVibe(_ url: URL) -> Parsed {
        func read(_ url: URL) -> [String: Any]? { json(try? String(contentsOf: url, encoding: .utf8)) }
        var p = Parsed()
        let folder = url.deletingLastPathComponent()
        let entry = read(url)?["entry"] as? [String: Any]
        let session = entry?["session"] as? [String: Any], metadata = entry?["metadata"] as? [String: Any]
        // A helper's session counts through the one that started it.
        p.entrypoint = session?["parentSessionId"] as? String
        p.cwd = metadata?["cwd"] as? String
        p.title = (session?["title"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? project(p.cwd)
        // The model picked in Vibe is an alias ("local"); meta.json has the name behind it.
        p.connection = metadata?["active_model"] as? String
        p.model = (read(folder.appendingPathComponent("meta.json"))?["config"] as? [String: Any])?["model_name"] as? String ?? p.connection ?? ""
        let status = (session?["status"] as? [String: Any])?["type"] as? String ?? ""
        p.ended = !["running", "compacting", "blocked"].contains(status)
        // While it runs, Vibe only writes when a step ends: a silent one is a model or a tool at work.
        p.pending = status == "running" || status == "compacting"
        if !p.ended {
            let journals = files(in: folder.appendingPathComponent("journal"), depthPattern: ["*.jsonl"], newerThan: .distantPast)
                .map(\.0).sorted { $0.lastPathComponent > $1.lastPathComponent }
            p.activity = journals.prefix(2).lazy.compactMap { self.lastValue("toolName", in: self.tail($0)) }.first.map(activity)
        }
        return p
    }

    // MARK: Aider

    /// Aider keeps no central list of sessions: only a history file in each project. So this looks in the folders
    /// running Aiders work in, and in those where another harness has worked since the app started.
    func aiderSessions(recent: TimeInterval, silence: TimeInterval, now: Date) -> [AgentSession] {
        guard fm.fileExists(atPath: home.appendingPathComponent(".aider").path) else { return [] }
        // Remembered, so an Aider that just quit still fades out like the others.
        projectFolders.formUnion(aiderFolders())
        var out: [AgentSession] = []
        for path in Set(projectFolders.compactMap(aiderHistory)) {
            guard let mtime = (try? fm.attributesOfItem(atPath: path))?[.modificationDate] as? Date, mtime > cutoff(recent, now) else { continue }
            let p = parsed(URL(fileURLWithPath: path), mtime) { parseAider($0) }
            let folder = (path as NSString).deletingLastPathComponent
            out.append(AgentSession(id: path, harness: .aider, model: .classify(p.model), modelName: p.model, title: project(folder) ?? "Aider",
                                    activity: p.activity, lastWrite: mtime,
                                    working: isWorking(mtime, ended: p.ended, now: now, quiet: silence, pending: p.pending), ended: p.ended, cwd: folder))
        }
        return out
    }

    /// The history file at the top of the project `folder` is in. Folders for which macOS would ask permission are left alone.
    private func aiderHistory(_ folder: String) -> String? {
        let asks = ["Desktop", "Documents", "Downloads", "Library"].map { home.appendingPathComponent($0).path } + ["/Volumes"]
        var dir = URL(fileURLWithPath: folder)
        if asks.contains(where: { dir.path == $0 || dir.path.hasPrefix($0 + "/") }) { return nil }
        while dir.path != "/" {
            let file = dir.appendingPathComponent(".aider.chat.history.md").path
            if fm.fileExists(atPath: file) { return file }
            if dir.path == home.path { return nil }
            dir.deleteLastPathComponent()
        }
        return nil
    }

    /// The history is Markdown: `####` is what you asked, `>` what Aider itself reports, the rest the model's answer,
    /// written in one go when it is complete. A report of the tokens used closes every answer.
    private func parseAider(_ url: URL) -> Parsed {
        var p = Parsed()
        p.ended = true
        for line in tail(url).split(separator: "\n") {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("# aider chat started at") {
                p = Parsed()
                p.ended = true
            } else if let r = line.range(of: #"^> (Main model|Model): "#, options: .regularExpression) {
                p.model = line[r.upperBound...].components(separatedBy: " with ").first ?? ""
            } else if line.hasPrefix("#### ") {
                let asked = line.dropFirst(5)
                let command = asked.hasPrefix("/") ? asked.split(separator: " ").first.map(String.init) : nil
                // "/add" and the like do not call the model.
                if asked == "<blank>" || command.map({ !["/ask", "/code", "/architect"].contains($0) }) ?? false { continue }
                p.ended = false
                p.pending = true
                p.activity = command == "/ask" ? "answering" : "editing"
            } else if line.hasPrefix("> Tokens: ") || line.hasPrefix("> ^C") {
                p.ended = true
            } else if line.hasPrefix("> litellm.") {
                p.pending = false       // the call failed; Aider may try again
            } else if line.range(of: #"^> (Edit the files|Attempt to fix .*)\? .*\by(es)?$"#, options: .regularExpression) != nil {
                p.ended = false
                p.pending = true
                p.activity = "editing"
            }
        }
        if p.ended { p.activity = nil }
        return p
    }
}

/// The folders running Aiders work in, from the process list. macOS shows a program your own processes without asking you.
enum AiderProcesses {
    static func folders() -> [String] {
        var pids = [pid_t](repeating: 0, count: 8192)
        let n = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard n > 0 else { return [] }
        return pids.prefix(Int(n)).compactMap { pid in
            var info = proc_bsdinfo()
            guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, Int32(MemoryLayout<proc_bsdinfo>.size)) > 0, info.pbi_uid == getuid() else { return nil }
            let name = withUnsafeBytes(of: &info.pbi_name) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }.lowercased()
            // Aider is a Python program, so its name is usually Python's.
            guard name.hasPrefix("python") || name.hasPrefix("aider"), arguments(pid).prefix(4).contains(where: isAider) else { return nil }
            var paths = proc_vnodepathinfo()
            guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &paths, Int32(MemoryLayout<proc_vnodepathinfo>.size)) > 0 else { return nil }
            let folder = withUnsafeBytes(of: &paths.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            return folder.isEmpty ? nil : folder
        }
    }

    static func isAider(_ argument: String) -> Bool { (argument as NSString).lastPathComponent == "aider" }

    private static func arguments(_ pid: pid_t) -> [String] {
        var mib = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return [] }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return [] }
        // The number of arguments, the program's path, padding, then the arguments themselves.
        let count = buffer.withUnsafeBytes { Int($0.loadUnaligned(as: Int32.self)) }
        let words = buffer[4..<size].split(separator: 0, omittingEmptySubsequences: true).prefix(count + 1)
        return words.dropFirst().map { String(decoding: $0, as: UTF8.self) }
    }
}
