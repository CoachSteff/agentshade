import Foundation

func renderArgumentsTests() {
    func parse(_ a: [String]) -> Result<RenderRequest, RenderArgumentError>? { parseRenderArguments(["Agentshade"] + a) }
    func fails(_ a: [String], _ e: RenderArgumentError, _ name: String) {
        check(parse(a) == .failure(e), "render args: \(name)")
    }
    check(parse([]) == nil, "render args: no flag launches the app")
    check(parse(["--render", "o.png", "--size", "640x400"]) == .success(RenderRequest(mode: .render, path: "o.png", width: 640, height: 400)), "render args: valid size")
    check(parse(["--render", "o.png"]) == .success(RenderRequest(mode: .render, path: "o.png", width: 2560, height: 1600)), "render args: default size")
    check(parse(["--render", "o.png", "--size", "16384x16384"]) == .success(RenderRequest(mode: .render, path: "o.png", width: 16384, height: 16384)), "render args: upper bound accepted")
    check(parse(["--explore", "o.png", "--select", "core"]) == .success(RenderRequest(mode: .explore(selection: "core"), path: "o.png", width: 1800, height: 1125)), "render args: valid explore")
    fails(["--render"], .missingPath("--render"), "render without path")
    fails(["--render", "--live"], .missingPath("--render"), "render with flag as path")
    fails(["--explore"], .missingPath("--explore"), "explore without path")
    fails(["--explore", "o.png"], .missingValue("--select"), "explore without select")
    fails(["--render", "o.png", "--size"], .missingValue("--size"), "size without value")
    for bad in ["1280", "abcxdef", "0x400", "-640x400", "infx400", "nanx400", "100000x100000", "16385x400", "640x", "1x2x3"] {
        fails(["--render", "o.png", "--size", bad], .invalidSize(bad), "size \(bad)")
    }
}
