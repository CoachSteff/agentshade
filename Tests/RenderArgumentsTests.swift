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
}
