import Foundation

/// The transcript formats a harness of your own can use: the ones a built-in reader takes from any folder.
enum HarnessFormat: String, Codable, CaseIterable, Identifiable {
    case claude, codex, vibe, opencode
    var id: String { rawValue }

    var name: String {
        switch self {
        case .claude: "Claude Code"
        case .codex: "Codex"
        case .vibe: "Mistral Vibe"
        case .opencode: "opencode"
        }
    }

    /// Where its files sit in the chosen folder, which may be the harness's whole transcript folder or one part of it.
    var patterns: [[String]] {
        switch self {
        case .claude: [["*.jsonl"], ["*", "*.jsonl"], ["projects", "*", "*.jsonl"]]
        case .codex: [["*.jsonl"], ["*", "*.jsonl"], ["*", "*", "*.jsonl"], ["*", "*", "*", "*.jsonl"],   // year, month, day
                       ["sessions", "*", "*", "*", "*.jsonl"]]
        case .vibe: Self.vibeFolders.map { ($0.isEmpty ? [] : $0.components(separatedBy: "/")) + ["*", "listing-summary.json"] }
        case .opencode: [["opencode.db"]]
        }
    }

    /// Vibe's session folder itself, or a Vibe home further up.
    static let vibeFolders = ["", "unified", "session/unified", "logs/session/unified"]
}

/// The symbols to choose from, none of them a built-in harness's own.
enum HarnessSymbol: String, Codable, CaseIterable, Identifiable {
    case sparkles, bolt = "bolt.fill", hammer = "hammer.fill", brain = "brain.head.profile", ant = "ant.fill"
    case leaf = "leaf.fill", flame = "flame.fill", star = "star.fill"
    var id: String { rawValue }
    var name: String {
        switch self {
        case .sparkles: "Sparkles"
        case .bolt: "Bolt"
        case .hammer: "Hammer"
        case .brain: "Brain"
        case .ant: "Ant"
        case .leaf: "Leaf"
        case .flame: "Flame"
        case .star: "Star"
        }
    }
}

/// A harness you added yourself: a folder of transcripts in a format Agentshade already reads.
struct CustomHarness: Codable, Hashable, Identifiable {
    var id = UUID()
    var name = ""
    var symbol = HarnessSymbol.sparkles
    var folder = ""
    var format = HarnessFormat.claude
    var isOn = true
}

/// The harness of a session: a built-in one or one of your own.
enum AnyHarness: Hashable, Identifiable {
    case builtIn(Harness)
    case custom(CustomHarness)

    static let claudeCode = builtIn(.claudeCode), codex = builtIn(.codex), craftAgents = builtIn(.craftAgents), antigravity = builtIn(.antigravity)
    static let geminiCLI = builtIn(.geminiCLI), yab = builtIn(.yab), agentSDK = builtIn(.agentSDK), cursor = builtIn(.cursor)
    static let opencode = builtIn(.opencode), mistralVibe = builtIn(.mistralVibe), aider = builtIn(.aider)

    var id: String {
        switch self {
        case .builtIn(let h): h.rawValue
        case .custom(let c): "custom-\(c.id.uuidString)"
        }
    }
    var name: String {
        switch self {
        case .builtIn(let h): h.name
        case .custom(let c): c.name
        }
    }
    var symbol: String {
        switch self {
        case .builtIn(let h): h.symbol
        case .custom(let c): c.symbol.rawValue
        }
    }
    var source: String {
        switch self {
        case .builtIn(let h): h.source
        case .custom(let c): (c.folder as NSString).abbreviatingWithTildeInPath
        }
    }

    /// The harness ring, in order: the big four always, others while they have sessions, your own last.
    static func ring(sessions: [AgentSession], disabled: [Harness]) -> [AnyHarness] {
        var out = [Harness.claudeCode, .codex, .craftAgents, .antigravity].filter { !disabled.contains($0) }.map(AnyHarness.builtIn)
        let present = Set(sessions.map(\.harness))
        for h in Harness.allCases.map(AnyHarness.builtIn) where !out.contains(h) && present.contains(h) { out.append(h) }
        return out + present.filter { !out.contains($0) }.sorted { ($0.name, $0.id) < ($1.name, $1.id) }
    }
}

// MARK: - Checking an entry before it is added

/// Why a harness of your own cannot be added as it is, in words for the sheet.
enum HarnessProblem: Equatable {
    case noName, noFolder
    case missing, unreadable
    case nothingThere(HarnessFormat)
    /// There are files, but none in this format; `looksLike` when another format fits.
    case wrongFormat(HarnessFormat, looksLike: HarnessFormat?)
    case alreadyAdded(String)

    var message: String {
        switch self {
        case .noName: "Give the harness a name."
        case .noFolder: "Choose the folder it writes its transcripts in."
        case .missing: "This folder does not exist."
        case .unreadable: "Agentshade cannot read this folder."
        case .nothingThere(let f): "There are no \(f.name) transcripts in this folder. Let the harness run once, or choose another folder."
        case .wrongFormat(let f, let other):
            "The files in this folder are not \(f.name) transcripts." + (other.map { " They look like \($0.name) ones." } ?? "")
        case .alreadyAdded(let name): "\(name) already reads this folder in this format."
        }
    }

    /// Nil when the harness can be added (or saved) among `others`.
    static func check(_ harness: CustomHarness, among others: [CustomHarness]) -> HarnessProblem? {
        if harness.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .noName }
        if let problem = folder(harness.folder) { return problem }
        let same = { (c: CustomHarness) in URL(fileURLWithPath: c.folder).resolvingSymlinksInPath().path }
        if let twin = others.first(where: { $0.id != harness.id && $0.format == harness.format && same($0) == same(harness) }) { return .alreadyAdded(twin.name) }

        let scanner = TranscriptScanner()
        if !scanner.transcripts(harness.format, in: harness.folder).isEmpty { return nil }
        if let other = HarnessFormat.allCases.first(where: { $0 != harness.format && !scanner.transcripts($0, in: harness.folder).isEmpty }) {
            return .wrongFormat(harness.format, looksLike: other)
        }
        let files = scanner.candidates(harness.format, in: harness.folder, newerThan: .distantPast)
        if files.isEmpty { return .nothingThere(harness.format) }
        return files.contains { FileManager.default.isReadableFile(atPath: $0.0.path) } ? .wrongFormat(harness.format, looksLike: nil) : .unreadable
    }

    /// Whether the folder itself can be read; also shown in the row of a harness whose folder has gone.
    static func folder(_ path: String) -> HarnessProblem? {
        if path.isEmpty { return .noFolder }
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), isFolder.boolValue else { return .missing }
        return (try? FileManager.default.contentsOfDirectory(atPath: path)) == nil ? .unreadable : nil
    }
}

extension [CustomHarness] {
    /// Adds the harness, or replaces the one with its id. When it cannot work nothing changes and the reason comes back.
    mutating func save(_ harness: CustomHarness) -> HarnessProblem? {
        if let problem = HarnessProblem.check(harness, among: self) { return problem }
        var harness = harness
        harness.name = harness.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let i = firstIndex(where: { $0.id == harness.id }) { self[i] = harness } else { append(harness) }
        return nil
    }
}

// MARK: - Reading

extension TranscriptScanner {
    /// The files in `folder` that could be this format's, going by their names.
    func candidates(_ format: HarnessFormat, in folder: String, newerThan: Date) -> [(URL, Date)] {
        let root = URL(fileURLWithPath: folder).resolvingSymlinksInPath()
        return format.patterns.flatMap { files(in: root, depthPattern: $0, newerThan: newerThan) }
            // Claude Code's helpers count through the session that started them.
            .filter { $0.0.deletingLastPathComponent().lastPathComponent != "subagents" }
    }

    /// The newest of those that really are in this format; looks at no more than twenty.
    func transcripts(_ format: HarnessFormat, in folder: String) -> [URL] {
        candidates(format, in: folder, newerThan: .distantPast).sorted { $0.1 > $1.1 }.prefix(20).map(\.0).filter { isTranscript($0, format) }
    }

    func isTranscript(_ url: URL, _ format: HarnessFormat) -> Bool {
        let key = "\(format.rawValue) \(url.path)"
        if recognised.contains(key) { return true }
        let fits: Bool
        switch format {
        case .claude:
            fits = lines(url).contains { ["user", "assistant"].contains($0["type"] as? String) && $0["message"] is [String: Any] }
        case .codex:
            fits = lines(url).contains { ["session_meta", "turn_context", "response_item", "event_msg"].contains($0["type"] as? String) && $0["payload"] is [String: Any] }
        case .vibe:
            let summary = (try? Data(contentsOf: url)).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            fits = (summary?["entry"] as? [String: Any])?["session"] is [String: Any]
        case .opencode:
            fits = DatabaseCopy(of: url)?.rows("SELECT 1 FROM sqlite_master WHERE name IN ('session', 'session_v2')")?.isEmpty == false
        }
        if fits { recognised.insert(key) }
        return fits
    }

    private func lines(_ url: URL) -> [[String: Any]] { lastLines(head(url), 40) + lastLines(tail(url, bytes: 64_000), 40) }

    /// Adds the sessions of your own harnesses to `out`. A session a built-in reader of the same format found already
    /// is not added again but renamed: you chose that folder, so it says more than the format does. Craft Agents and
    /// Yab recognise their sessions by more than the format, so those keep their names.
    func addCustomSessions(_ harnesses: [CustomHarness], to out: inout [AgentSession], tokenSources: inout [String: (URL, TokenFormat)],
                           recent: TimeInterval, silence: TimeInterval, now: Date) {
        guard !harnesses.isEmpty else { return }
        /// Which session each file belongs to, by the file itself, so a link or another spelling of its path is no new session.
        var known: [String: Int] = [:]
        for (i, s) in out.enumerated() {
            if let k = identity(s) { known[k] = i }
            if let (url, _) = tokenSources[s.id], let k = identity(url.path) { known[k] = i }
        }
        let renamable: Set<AnyHarness> = [.claudeCode, .agentSDK, .codex, .mistralVibe, .opencode]
        for harness in harnesses {
            for var s in sessions(of: harness, recent: recent, silence: silence, now: now) {
                guard let key = identity(s) else { continue }
                if let i = known[key] {
                    if renamable.contains(out[i].harness) { out[i].harness = .custom(harness) }
                    continue
                }
                s.harness = .custom(harness)
                known[key] = out.count
                out.append(s)
                switch harness.format {
                case .claude: tokenSources[s.id] = (URL(fileURLWithPath: s.id), .claude)
                case .codex: tokenSources[s.id] = (URL(fileURLWithPath: s.id), .codex)
                case .vibe, .opencode: break
                }
            }
        }
    }

    private func identity(_ path: String) -> String? {
        var st = stat()
        return stat(path, &st) == 0 ? "\(st.st_dev):\(st.st_ino)" : nil
    }

    /// A database holds many sessions, so there the file alone is not enough.
    private func identity(_ s: AgentSession) -> String? {
        identity(s.transcript).map { $0 + s.id.dropFirst(s.transcript.count) }
    }

    private func sessions(of harness: CustomHarness, recent: TimeInterval, silence: TimeInterval, now: Date) -> [AgentSession] {
        let root = URL(fileURLWithPath: harness.folder).resolvingSymlinksInPath()
        switch harness.format {
        case .vibe:
            return HarnessFormat.vibeFolders.flatMap { vibeSessions(in: $0.isEmpty ? root : root.appendingPathComponent($0), recent: recent, silence: silence, now: now) }
        case .opencode:
            return opencodeSessions(in: root, recent: recent, silence: silence, now: now)
        case .claude, .codex:
            let since = now.addingTimeInterval(-max(recent, harness.format == .claude ? 3600 : Self.pendingGrace))
            return candidates(harness.format, in: harness.folder, newerThan: since).compactMap { url, fileTime in
                guard isTranscript(url, harness.format) else { return nil }
                let p = parsed(url, fileTime) { harness.format == .claude ? parseClaude($0) : parseCodex($0) }
                let mtime = harness.format == .claude && !p.ended ? max(fileTime, helpersWrote(url, since: fileTime)) : fileTime
                let model = p.model.isEmpty && harness.format == .codex ? "gpt" : p.model
                return AgentSession(id: url.path, harness: .custom(harness), model: .classify(model), modelName: p.model,
                                    title: p.title ?? harness.name, activity: p.activity, lastWrite: mtime,
                                    working: isWorking(mtime, ended: p.ended, now: now, quiet: silence, pending: p.pending), ended: p.ended, cwd: p.cwd)
            }
        }
    }
}
