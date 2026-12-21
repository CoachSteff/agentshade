import Foundation

/// Largest width or height `--size` accepts, in points.
let renderSizeLimit = 16384.0

/// A valid `--render` or `--explore` request, ready for the renderer.
struct RenderRequest: Equatable {
    enum Mode: Equatable { case render, explore(selection: String) }
    var mode: Mode
    var path: String
    var width: Double
    var height: Double
}

/// Why a `--render` / `--explore` command line was refused. Each case is a usage error (exit 2).
enum RenderArgumentError: Error, Equatable {
    case missingPath(String)
    case missingValue(String)
    case invalidSize(String)

    var message: String {
        switch self {
        case .missingPath(let flag):
            return "\(flag) needs an output path, for example \(flag) out.png"
        case .missingValue(let flag):
            return "\(flag) needs a value"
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
        return .success(RenderRequest(mode: .explore(selection: sel), path: path, width: 1800, height: 1125))
    }
    if missing("--size") { return .failure(.missingValue("--size")) }
    var width = 2560.0, height = 1600.0
    if let raw = value("--size") {
        guard let size = parseRenderSize(raw) else { return .failure(.invalidSize(raw)) }
        (width, height) = size
    }
    return .success(RenderRequest(mode: .render, path: path, width: width, height: height))
}

/// Parses "WIDTHxHEIGHT" into two finite numbers from 1 to `renderSizeLimit`.
func parseRenderSize(_ raw: String) -> (Double, Double)? {
    let parts = raw.split(separator: "x", omittingEmptySubsequences: false)
    guard parts.count == 2, let w = Double(parts[0]), let h = Double(parts[1]),
          w.isFinite, h.isFinite, w >= 1, h >= 1, w <= renderSizeLimit, h <= renderSizeLimit else { return nil }
    return (w, h)
}
