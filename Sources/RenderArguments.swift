import Foundation

/// Largest width or height `--size` accepts, in points.
let renderSizeLimit = 16384.0

/// A valid `--render` or `--explore` request, ready for the renderer.
struct RenderRequest: Equatable {
    enum Mode: Equatable { case render, explore(selection: String, focus: String? = nil) }
    var mode: Mode
    var path: String
    var width: Double
    var height: Double
    /// `--agents`: the titles of the sample agents to draw (all of them when nil); `--done`: those of them shown as finished.
    var agents: [String]? = nil
    var done: [String] = []
    /// `--time`: the scene clock, in seconds since 1 January 2001 (now when nil); `--phase`: the map's rotation in degrees
    /// (40, the settled still, when nil); `--layer`: only part of the scene. Together they let the website's live picture be
    /// checked against the app at the same moment.
    var time: Double? = nil
    var phase: Double? = nil
    var layer = SceneLayer.all
    /// `--return-corner`: where `--explore` draws the "Return to work" button, whatever the saved settings say.
    var returnCorner = ReturnCorner.topRight
}

/// Why a `--render` / `--explore` command line was refused. Each case is a usage error (exit 2).
enum RenderArgumentError: Error, Equatable {
    case missingPath(String)
    case missingValue(String)
    case invalidSize(String)
    case invalidTarget(String)
    case unknownAgent(String)
    case sampleWithLive
    case invalidNumber(String, String)
    case invalidLayer(String)
    case invalidCorner(String)

    var message: String {
        switch self {
        case .missingPath(let flag):
            return "\(flag) needs an output path, for example \(flag) out.png"
        case .missingValue(let flag):
            return "\(flag) needs a value"
        case .invalidTarget(let raw):
            return "--focus must be core, session:ID, harness:NAME, model:NAME or group:N, got '\(raw)'"
        case .unknownAgent(let name):
            return "--agents and --done take sample agent titles separated by commas, such as \(AgentMonitor.demoSessions().map(\.title).joined(separator: ",")); got '\(name)'"
        case .invalidNumber(let flag, let raw):
            return "\(flag) needs a number, got '\(raw)'"
        case .invalidLayer(let raw):
            return "--layer must be base, twinkle0, twinkle1, twinkle2, twinkle3 or icons, got '\(raw)'"
        case .invalidCorner(let raw):
            return "--return-corner must be \(ReturnCorner.allCases.map(\.argument).joined(separator: ", ")), got '\(raw)'"
        case .sampleWithLive:
            return "--agents and --done pick sample agents, so they cannot be used with --live"
        case .invalidSize(let raw):
            return "--size must be WIDTHxHEIGHT with two numbers from 1 to \(Int(renderSizeLimit)), for example 2560x1600, got '\(raw)'"
        }
    }
}

/// Reads the `--render` / `--explore` options from the full argument list (including the program name).
/// Returns nil when neither flag is present, so the app launches as usual.
func parseRenderArguments(_ args: [String]) -> Result<RenderRequest, RenderArgumentError>? {
    let flag: String
    if args.contains("--render") { flag = "--render" } else if args.contains("--explore") { flag = "--explore" } else { return nil }
    let i = args.firstIndex(of: flag)!

    func value(_ f: String) -> String? {
        args.firstIndex(of: f).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil }
    }
    func missing(_ f: String) -> Bool { args.contains(f) && value(f) == nil }

    guard i + 1 < args.count, !args[i + 1].hasPrefix("-") else { return .failure(.missingPath(flag)) }
    let path = args[i + 1]

    if flag == "--explore" {
        guard let sel = value("--select"), !sel.hasPrefix("-") else { return .failure(.missingValue("--select")) }
        var focus: String?
        if args.contains("--focus") {
            guard let f = value("--focus"), !f.hasPrefix("-") else { return .failure(.missingValue("--focus")) }
            guard isExploreTarget(f) else { return .failure(.invalidTarget(f)) }
            focus = f
        }
        var request = RenderRequest(mode: .explore(selection: sel, focus: focus), path: path, width: 1800, height: 1125)
        if args.contains("--return-corner") {
            guard let v = value("--return-corner"), !v.hasPrefix("-") else { return .failure(.missingValue("--return-corner")) }
            guard let corner = ReturnCorner(argument: v) else { return .failure(.invalidCorner(v)) }
            request.returnCorner = corner
        }
        return .success(request)
    }
    if missing("--size") { return .failure(.missingValue("--size")) }
    var width = 2560.0, height = 1600.0
    if let raw = value("--size") {
        guard let size = parseRenderSize(raw) else { return .failure(.invalidSize(raw)) }
        (width, height) = size
    }
    var request = RenderRequest(mode: .render, path: path, width: width, height: height)
    for f in ["--agents", "--done"] where args.contains(f) {
        guard let v = value(f), !v.hasPrefix("-") else { return .failure(.missingValue(f)) }
        let names = v.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if f == "--agents" { request.agents = names } else { request.done = names }
    }
    for f in ["--time", "--phase"] where args.contains(f) {
        // A negative number is a value here, not a flag.
        guard let v = value(f) else { return .failure(.missingValue(f)) }
        guard let n = Double(v), n.isFinite else { return .failure(v.hasPrefix("--") ? .missingValue(f) : .invalidNumber(f, v)) }
        if f == "--time" { request.time = n } else { request.phase = n }
    }
    if args.contains("--layer") {
        guard let v = value("--layer"), !v.hasPrefix("-") else { return .failure(.missingValue("--layer")) }
        guard let layer = SceneLayer(argument: v) else { return .failure(.invalidLayer(v)) }
        request.layer = layer
    }
    if args.contains("--live") && (request.agents != nil || !request.done.isEmpty) { return .failure(.sampleWithLive) }
    if case .failure(let e) = pickSampleSessions(AgentMonitor.demoSessions(), agents: request.agents, done: request.done) { return .failure(e) }
    return .success(request)
}

/// The sample agents a `--render` draws: only those named in `agents` (by title, any case; all when nil), in their usual
/// order, with those named in `done` shown as finished. A name that is not a sample agent is refused.
func pickSampleSessions(_ all: [AgentSession], agents: [String]?, done: [String]) -> Result<[AgentSession], RenderArgumentError> {
    let known = Set(all.map { $0.title.lowercased() })
    for name in (agents ?? []) + done where !known.contains(name.lowercased()) { return .failure(.unknownAgent(name)) }
    let keep = agents.map { Set($0.map { $0.lowercased() }) }
    let finished = Set(done.map { $0.lowercased() })
    return .success(all.compactMap { s in
        guard keep?.contains(s.title.lowercased()) ?? true else { return nil }
        var s = s
        if finished.contains(s.title.lowercased()) { s.working = false; s.activity = nil }
        return s
    })
}

/// Parses "WIDTHxHEIGHT" into two finite numbers from 1 to `renderSizeLimit`.
func parseRenderSize(_ raw: String) -> (Double, Double)? {
    let parts = raw.split(separator: "x", omittingEmptySubsequences: false)
    guard parts.count == 2, let w = Double(parts[0]), let h = Double(parts[1]),
          w.isFinite, h.isFinite, w >= 1, h >= 1, w <= renderSizeLimit, h <= renderSizeLimit else { return nil }
    return (w, h)
}

/// True for the ids Explore uses: "core", "session:…", "harness:<known>", "model:<known>" or "group:<number>".
func isExploreTarget(_ id: String) -> Bool {
    if id == "core" { return true }
    let parts = id.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
    guard parts.count == 2, !parts[1].isEmpty else { return false }
    switch parts[0] {
    case "session": return true
    case "harness": return Harness(rawValue: parts[1]) != nil
    case "model": return ModelFamily(rawValue: parts[1]) != nil
    case "group": return Int(parts[1]).map { $0 >= 0 } ?? false
    default: return false
    }
}
