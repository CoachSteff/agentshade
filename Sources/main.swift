import AppKit
import SwiftUI

let args = CommandLine.arguments
func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } }

@MainActor
func writePNG<V: View>(_ view: V, to path: String, scale: CGFloat = 1) {
    func fail(_ why: String) -> Never {
        FileHandle.standardError.write("cannot write \(path): \(why)\n".data(using: .utf8)!)
        exit(1)
    }
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    guard let cg = renderer.cgImage, let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else {
        fail("the image could not be drawn")
    }
    do { try png.write(to: URL(fileURLWithPath: path)) } catch { fail(error.localizedDescription) }
}

// `Agentshade --scan` prints the sessions it can see right now.
if args.contains("--scan") {
    let found = TranscriptScanner().scan(recent: 600, silence: 120, custom: ShadeSettings.load().customHarnesses.filter(\.isOn))
    for s in found.sorted(by: { $0.lastWrite > $1.lastWrite }) {
        let age = Int(Date().timeIntervalSince(s.lastWrite))
        print("\(s.working ? "WORKING" : "idle   ")  \(s.harness.name.padding(toLength: 13, withPad: " ", startingAt: 0)) \(s.model.name.padding(toLength: 8, withPad: " ", startingAt: 0)) \(s.modelName.padding(toLength: 20, withPad: " ", startingAt: 0)) \(s.title)  [\(s.activity ?? "-")]  \(age)s ago")
    }
    if found.isEmpty { print("No sessions in the last ten minutes.") }
    exit(0)
}

// `Agentshade --hotkey` prints which physical key the shortcut uses on this keyboard (0 = QWERTY A, 12 = AZERTY A).
if args.contains("--hotkey") {
    print("A is key code \(HotKey.keyCode(for: "a").map(String.init) ?? "unknown")")
    exit(0)
}

// `Agentshade --quiet` says whether anything would keep the overlay away right now.
if args.contains("--quiet") {
    MainActor.assumeIsolated {
        var s = ShadeSettings.load()
        s.quietCalls = true; s.quietDisplayAwake = true
        let q = QuietDetector()
        print("microphone in use: \(q.microphoneInUse())  camera in use: \(q.cameraInUse())")
        print("display kept awake by: \(q.displayKeptAwakeBy() ?? "nobody")  calendar access: \(q.calendarAccess)")
        print("quiet now: \(q.reason(s) ?? "no")")
        exit(0)
    }
}

// `Agentshade --render out.png [--size 2560x1600] [--live]` writes one frame of the overlay, with sample agents unless --live;
// `--agents "agentshade,invoice-service"` draws only those sample agents and `--done "agentshade"` shows those as finished.
// `--time <seconds since 2001> --phase <degrees>` draw a chosen moment, `--layer base|twinkle0…3|icons` only part of it (the website's live picture).
// `Agentshade --explore out.png --select session:…|harness:craftAgents|model:claude|core|group:1 [--focus <same kinds>]` draws the overlay with sample agents, that selection and, with --focus, the keyboard focus ring there.
// `--select none` leaves the panel closed; `--return-corner top-left|top-right|bottom-left|bottom-right` places the "Return to work" button (top right unless given).
// Bad arguments print one line to stderr and exit 2; a failed write exits 1. Neither reaches the app.
if let parsed = parseRenderArguments(args) {
    let request: RenderRequest
    switch parsed {
    case .failure(let e):
        FileHandle.standardError.write("\(e.message)\n".data(using: .utf8)!)
        exit(2)
    case .success(let r): request = r
    }
    MainActor.assumeIsolated {
        switch request.mode {
        case .render:
            let sample = (try? pickSampleSessions(AgentMonitor.demoSessions(), agents: request.agents, done: request.done).get()) ?? []
            let sessions = args.contains("--live") ? TranscriptScanner().scan(recent: 600, silence: 120, custom: ShadeSettings.load().customHarnesses.filter(\.isOn)) : sample
            var settings = ShadeSettings.load()
            settings.demo = false
            if let theme = value("--theme").flatMap(ThemeID.init(rawValue:)) { settings.theme = theme }
            if let style = value("--text").flatMap(TextStyle.init(rawValue:)) { settings.textStyle = style }
            if let font = value("--font") { settings.textStyle = .font; settings.scriptFont = font }
            let date = request.time.map { Date(timeIntervalSinceReferenceDate: $0) } ?? Date()
            var input = SceneInput(sessions: sessions, settings: settings, busySince: date.addingTimeInterval(-754),
                                   lastFinished: nil, shownAt: nil,
                                   sky: settings.vaultStars ? (value("--vault") ?? settings.vaultPath ?? VaultMonitor.defaultPath).flatMap { VaultReader().read(URL(fileURLWithPath: $0)) } : nil)
            input.layer = request.layer
            // The first frame draws at memory.phase + 40 (SceneRenderer.draw), so --phase P starts the memory at P - 40.
            let memory = SceneMemory()
            memory.phase = (request.phase ?? 40) - 40
            if request.layer == .icons {
                writePNG(HarnessIconStrip().frame(width: 64 * Double(Harness.allCases.count), height: 64), to: request.path)
            } else {
                writePNG(SceneView(input: input, fixedDate: date, memory: memory).frame(width: request.width, height: request.height), to: request.path)
            }
        case .explore(let sel, let focus):
            let state = ShadeState()
            state.persist = false
            state.settings.theme = value("--theme").flatMap(ThemeID.init(rawValue:)) ?? .space
            state.settings.textStyle = .readable
            state.settings.demo = false
            state.settings.returnCorner = request.returnCorner
            let monitor = AgentMonitor()
            monitor.demo = true
            let vault = VaultMonitor()
            vault.sky = (value("--vault") ?? VaultMonitor.defaultPath).flatMap { VaultReader().read(URL(fileURLWithPath: $0)) }
            let view = OverlayRoot(state: state, monitor: monitor, vault: vault, selection: sel == "none" ? nil : sel, focus: focus, leave: {})
            writePNG(view.frame(width: request.width, height: request.height), to: request.path)
        }
        exit(0)
    }
}

// `Agentshade --icon out.png` draws the app icon at 1024 px.
if let out = value("--icon") {
    MainActor.assumeIsolated {
        writePNG(AppIcon().frame(width: 1024, height: 1024), to: out)
        exit(0)
    }
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

/// The harness symbols as the overlay draws them (SceneRenderer.harnessNode), white, each fitted into a 64 pt square,
/// in `Harness.allCases` order: the website's live picture tints and places them itself (`--layer icons`).
struct HarnessIconStrip: View {
    var body: some View {
        Canvas { gc, _ in
            for (i, h) in Harness.allCases.enumerated() {
                var icon = gc.resolve(Image(systemName: h.symbol))
                icon.shading = .color(.white)
                let side = 64.0
                let asp = icon.size.width / max(1, icon.size.height)
                let w = asp >= 1 ? side : side * asp, hh = asp >= 1 ? side / asp : side
                gc.draw(icon, in: CGRect(x: Double(i) * side + (side - w) / 2, y: (side - hh) / 2, width: w, height: hh))
            }
        }
    }
}

/// The app icon: the brain glowing inside its rings, on a deep squircle.
struct AppIcon: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 230, style: .continuous)
        ZStack {
            shape.fill(RadialGradient(colors: [Color(hex: "2A2370"), Color(hex: "0B0B22"), Color(hex: "04040C")],
                                      center: .center, startRadius: 0, endRadius: 600))
            ForEach(Array([0.34, 0.58, 0.81].enumerated()), id: \.offset) { i, f in
                Circle().strokeBorder(.white.opacity(0.18 - Double(i) * 0.04), lineWidth: 6)
                    .frame(width: 824 * f + 120, height: 824 * f + 120)
            }
            ForEach(Array(ModelFamily.core.enumerated()), id: \.offset) { i, m in
                let a = -Double.pi / 2 + Double(i) / 5 * 2 * .pi
                let r = (824 * 0.34 + 120) / 2
                Circle().fill(m.color).frame(width: 46, height: 46)
                    .shadow(color: m.color, radius: 18)
                    .offset(x: cos(a) * r, y: sin(a) * r)
            }
            Circle().fill(RadialGradient(colors: [Color(hex: "A9C4FF").opacity(0.75), Color(hex: "7C6CFF").opacity(0.2), .clear],
                                         center: .center, startRadius: 0, endRadius: 260))
                .frame(width: 520, height: 520)
            Image(systemName: "brain")
                .font(.system(size: 250, weight: .regular))
                .foregroundStyle(.white)
                .shadow(color: Color(hex: "B9CCFF"), radius: 30)
        }
        .frame(width: 824, height: 824)
        .clipShape(shape)
        .frame(width: 1024, height: 1024)
    }
}
