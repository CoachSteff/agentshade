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
    check(parse(["--explore", "o.png", "--select", "core", "--focus", "model:claude"]) == .success(RenderRequest(mode: .explore(selection: "core", focus: "model:claude"), path: "o.png", width: 1800, height: 1125)), "render args: explore with focus")
    fails(["--explore", "o.png", "--select", "core", "--focus"], .missingValue("--focus"), "focus without value")
    fails(["--explore", "o.png", "--select", "core", "--focus", "--live"], .missingValue("--focus"), "focus with flag as value")
    for bad in ["nope", "model:gpt9", "harness:", "harness:vim", "group:x", "group:-1", "session:", "core:1"] {
        fails(["--explore", "o.png", "--select", "core", "--focus", bad], .invalidTarget(bad), "focus \(bad)")
    }
    for good in ["core", "session:abc", "harness:codex", "group:0"] {
        check(parse(["--explore", "o.png", "--select", "core", "--focus", good]) == .success(RenderRequest(mode: .explore(selection: "core", focus: good), path: "o.png", width: 1800, height: 1125)), "render args: focus \(good) accepted")
    }
    for corner in ReturnCorner.allCases {
        var placed = RenderRequest(mode: .explore(selection: "core"), path: "o.png", width: 1800, height: 1125)
        placed.returnCorner = corner
        check(parse(["--explore", "o.png", "--select", "core", "--return-corner", corner.argument]) == .success(placed), "render args: return corner \(corner.argument)")
    }
    check(ReturnCorner.allCases.map(\.argument) == ["top-left", "top-right", "bottom-left", "bottom-right"], "render args: return corner names")
    fails(["--explore", "o.png", "--select", "core", "--return-corner"], .missingValue("--return-corner"), "return corner without value")
    fails(["--explore", "o.png", "--select", "core", "--return-corner", "--focus", "core"], .missingValue("--return-corner"), "return corner with flag as value")
    for bad in ["left", "topLeft", "TOP-LEFT", "middle"] {
        fails(["--explore", "o.png", "--select", "core", "--return-corner", bad], .invalidCorner(bad), "return corner \(bad)")
    }
    fails(["--render", "o.png", "--size"], .missingValue("--size"), "size without value")
    for bad in ["1280", "abcxdef", "0x400", "-640x400", "infx400", "nanx400", "100000x100000", "16385x400", "640x", "1x2x3"] {
        fails(["--render", "o.png", "--size", bad], .invalidSize(bad), "size \(bad)")
    }
    // --agents and --done pick sample agents for the website's hero frames.
    check(parse(["--render", "o.png", "--agents", "agentshade, invoice-service", "--done", "AGENTSHADE"]) == .success(RenderRequest(mode: .render, path: "o.png", width: 2560, height: 1600, agents: ["agentshade", "invoice-service"], done: ["AGENTSHADE"])), "render args: agents and done")
    fails(["--render", "o.png", "--agents"], .missingValue("--agents"), "agents without value")
    fails(["--render", "o.png", "--done", "--live"], .missingValue("--done"), "done with flag as value")
    fails(["--render", "o.png", "--agents", "agentshade,nobody"], .unknownAgent("nobody"), "unknown agent")
    fails(["--render", "o.png", "--done", "nobody"], .unknownAgent("nobody"), "unknown done agent")
    fails(["--render", "o.png", "--live", "--agents", "agentshade"], .sampleWithLive, "agents with live")
    let all = AgentMonitor.demoSessions()
    let picked = (try? pickSampleSessions(all, agents: ["Draft newsletter", "agentshade", "invoice-service"], done: ["invoice-service"]).get()) ?? []
    check(picked.map(\.title) == ["agentshade", "invoice-service", "Draft newsletter"], "render args: picked agents keep the sample order")
    check(picked.map(\.working) == [true, false, true] && picked[1].activity == nil, "render args: done agents are finished")
    check(((try? pickSampleSessions(all, agents: nil, done: []).get()) ?? []) == all, "render args: no --agents draws every sample agent")
    check(RenderArgumentError.unknownAgent("x").message.contains("invoice-service"), "render args: unknown agent lists the sample titles")

    // --time, --phase and --layer draw the website's live-picture layers and the frames it is checked against.
    var timed = RenderRequest(mode: .render, path: "o.png", width: 2560, height: 1600)
    timed.time = 819_560_000; timed.phase = -12.5; timed.layer = .twinkle(2)
    check(parse(["--render", "o.png", "--time", "819560000", "--phase", "-12.5", "--layer", "twinkle2"]) == .success(timed), "render args: time, phase and layer")
    let plain: RenderRequest? = try? parse(["--render", "o.png"])?.get()
    check(plain != nil && plain?.time == nil && plain?.phase == nil && plain?.layer == .all, "render args: no time, phase or layer by default")
    fails(["--render", "o.png", "--time"], .missingValue("--time"), "time without value")
    fails(["--render", "o.png", "--phase", "--layer", "base"], .missingValue("--phase"), "phase with flag as value")
    fails(["--render", "o.png", "--phase", "fast"], .invalidNumber("--phase", "fast"), "phase not a number")
    fails(["--render", "o.png", "--time", "inf"], .invalidNumber("--time", "inf"), "time not finite")
    fails(["--render", "o.png", "--layer"], .missingValue("--layer"), "layer without value")
    for bad in ["twinkle4", "twinkle", "stars", "BASE"] { fails(["--render", "o.png", "--layer", bad], .invalidLayer(bad), "layer \(bad)") }
    check(["base", "twinkle0", "twinkle3", "icons"].map { SceneLayer(argument: $0) } == [.base, .twinkle(0), .twinkle(3), .icons], "render args: layer names")
    check(SceneLayer.twinkle(1).onBlack && !SceneLayer.base.onBlack && !SceneLayer.all.onBlack, "render args: only twinkle layers sit on black")
    // Light pulses start at the same spot in every run; the website (shade.js) uses the same sum of code points.
    check(pathSeed("demo-claudeCode-agentshade") == pathSeed("demo-claudeCode-agentshade"), "path seed: stable")
    check(pathSeed("ab") == Double((97 + 98) % 97) && pathSeed("") == 0, "path seed: sum of code points modulo 97")
}
