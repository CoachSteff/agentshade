import AppKit
import SwiftUI

/// Everything the scene needs for one frame.
struct SceneInput {
    var sessions: [AgentSession]
    var settings: ShadeSettings
    var busySince: Date?
    var lastFinished: Date?
    /// When the overlay appeared; the opening plays from here. nil draws the settled scene.
    var shownAt: Date?
    /// Notes from a vault, drawn as the night sky. nil draws decorative stars.
    var sky: Sky? = nil
    /// Draws the hint about returning to work; off in the Settings preview.
    var showHint = true
    /// What you clicked and what the pointer is over: "session:…", "harness:…", "model:…", "group:3" or "core".
    var selection: String? = nil
    var hover: String? = nil
    /// The target the keyboard is on; drawn as a solid double ring.
    var focus: String? = nil
    /// The corner with Explore's "Return to work" button; the clock or the legend makes room for it there.
    var returnCorner: ReturnCorner? = nil
    var hint = "Move the mouse, click or press Esc to return"
    /// Draws only part of the scene, for the website's live picture (render-only `--layer`).
    var layer = SceneLayer.all
}

/// Which part of the scene a render draws. The website draws the moving parts itself over these.
enum SceneLayer: Equatable {
    /// The whole scene, as on screen.
    case all
    /// What stays still while the map turns: the background colour, the vault's constellation lines
    /// and names, the headline, hint, date and legend. No nebulae, stars, rings, paths, nodes,
    /// time, counts and timer under the headline, or vignette.
    case base
    /// Only the vault stars that follow twinkle phase 0...3, at full brightness, on black.
    case twinkle(Int)
    /// The harness symbols in white, one 64 pt square each, in `Harness.allCases` order.
    case icons

    /// Parses `--layer` values: base, twinkle0 to twinkle3, icons.
    init?(argument: String) {
        switch argument {
        case "base": self = .base
        case "icons": self = .icons
        case "twinkle0", "twinkle1", "twinkle2", "twinkle3": self = .twinkle(Int(String(argument.last!))!)
        default: return nil
        }
    }

    /// Twinkle layers are added onto the picture, so they sit on pure black.
    var onBlack: Bool { if case .twinkle = self { return true } else { return false } }
}

/// Where along its path a session's light pulses start: the same for the same session in every run
/// (`hashValue` changes per process), so two renders of the same moment match.
func pathSeed(_ id: String) -> Double {
    Double(id.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 97)
}

/// The overlay: a glowing brain inside rings of models, harnesses and sessions, all slowly turning.
struct SceneView: View {
    let input: SceneInput
    var paused = false
    var maxFPS: Double? = nil
    var fixedDate: Date? = nil
    /// Pass one in to hit-test clicks against what was drawn; otherwise the view keeps its own.
    var memory: SceneMemory? = nil
    @State private var ownMemory = SceneMemory()

    var body: some View {
        let fps = maxFPS ?? Double(input.settings.frameRate.rawValue)
        if let fixedDate {
            canvas(fixedDate)
        } else {
            TimelineView(.animation(minimumInterval: 1 / fps, paused: paused)) { tl in
                canvas(tl.date)
            }
        }
    }

    private func canvas(_ date: Date) -> some View {
        Canvas(rendersAsynchronously: false) { gc, size in
            SceneRenderer(input: input, memory: memory ?? ownMemory, date: date, size: size).draw(&gc)
        }
        .background(input.layer.onBlack ? Color.black : input.settings.theme.theme.base.color())
    }
}

/// State carried between frames: smoothed node positions, fade-ins, rotation phases.
final class SceneMemory {
    /// Clickable spots from the last frame, for hover and click.
    struct Target { var id: String; var point: CGPoint; var radius: Double }
    var targets: [Target] = []

    func hit(_ p: CGPoint) -> String? {
        targets.filter { hypot($0.point.x - p.x, $0.point.y - p.y) <= $0.radius }
            .min { hypot($0.point.x - p.x, $0.point.y - p.y) / $0.radius < hypot($1.point.x - p.x, $1.point.y - p.y) / $1.radius }?.id
    }

    struct Node { var slot: Double; var presence: Double; var session: AgentSession? }
    var nodes: [String: Node] = [:]
    var lastTime: Double?
    var phase: Double = 0
    var settled = false
    /// The line around the dial, made once and turned every frame.
    let dialText = TurningText()

    static let stars: [(x: Double, y: Double, size: Double, phase: Double, depth: Double)] = {
        var g = SeededRandom(seed: 7)
        return (0..<340).map { _ in (g.next(), g.next(), 0.4 + pow(g.next(), 3) * 1.8, g.next() * 6.28, 0.2 + g.next() * 0.8) }
    }()

    static let dust: [(r: Double, a: Double, size: Double, speed: Double, wobble: Double)] = {
        var g = SeededRandom(seed: 11)
        return (0..<220).map { _ in (0.16 + pow(g.next(), 0.8) * 1.0, g.next() * 6.283, 0.5 + g.next() * 1.6, 0.4 + g.next(), g.next() * 6.28) }
    }()

    /// The core: stars packed densely towards the middle of a sphere.
    static let cluster: [(p: SIMD3<Double>, size: Double)] = {
        var g = SeededRandom(seed: 19)
        return (0..<900).map { _ in
            let z = g.next() * 2 - 1, th = g.next() * 2 * .pi, rr = sqrt(1 - z * z)
            let r = pow(g.next(), 2.3)
            return (SIMD3(cos(th) * rr * r, z * r, sin(th) * rr * r), 0.5 + pow(g.next(), 4) * 2.2)
        }
    }()

    static let grain: Image = {
        let side = 192
        var g = SeededRandom(seed: 5)
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        for i in 0..<(side * side) {
            let v = UInt8(g.next() * 255)
            bytes[i * 4] = v; bytes[i * 4 + 1] = v; bytes[i * 4 + 2] = v; bytes[i * 4 + 3] = 255
        }
        let provider = CGDataProvider(data: Data(bytes) as CFData)!
        let cg = CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                         provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        return Image(decorative: cg, scale: 1)
    }()
}

struct SeededRandom {
    var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 | 1 }
    mutating func next() -> Double {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000
    }
}

// MARK: - Renderer

private struct RingNode {
    var id: String
    var angle: Double
    var radius: Double
    var point: CGPoint
    var presence: Double
    var rgb: RGB
    var active: Bool
}

struct SceneRenderer {
    let input: SceneInput
    let memory: SceneMemory
    let date: Date
    let size: CGSize

    private var s: ShadeSettings { input.settings }

    private var th: Theme { s.theme.theme }
    private var ink: RGB { th.ink }
    private func tint(_ m: ModelFamily) -> RGB { th.tint(m) }
    private func starTint(_ hex: String) -> RGB { RGB(hex: hex).mix(th.stars, 0.55) }

    private func sys(_ size: Double, weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: th.design) }

    private var focusID: String? { input.selection ?? input.hover }

    /// The sessions the selection (or hover) is about; nil when nothing narrows the view.
    private var focus: Set<String>? {
        guard let f = focusID else { return nil }
        let parts = f.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        switch parts[0] {
        case "session": return [parts[1]]
        case "harness": return Set(input.sessions.filter { $0.harness.id == parts[1] }.map(\.id))
        case "model": return Set(input.sessions.filter { $0.model.rawValue == parts[1] }.map(\.id))
        default: return nil
        }
    }

    private func dim(_ on: Bool) -> Double { on ? 1 : 0.16 }

    /// Names, counts and status in Braille when chosen; the clock, legend and the way out stay readable.
    private func b(_ text: String) -> String { s.textStyle.write(text) }

    /// The face for those same words: the chosen installed font, or the system font.
    private func face(_ size: Double, weight: Font.Weight = .regular) -> Font {
        if s.textStyle == .font, !s.scriptFont.isEmpty { return .custom(s.scriptFont, size: size * 1.15) }
        return .system(size: size, weight: weight, design: th.design)
    }

    /// The same face for drawing letter outlines.
    private func outlineFace(_ size: Double, weight: NSFont.Weight) -> NSFont {
        if s.textStyle == .font, !s.scriptFont.isEmpty { return CTFontCreateWithName(s.scriptFont as CFString, size * 1.15, nil) }
        let font = NSFont.systemFont(ofSize: size, weight: weight)
        let design: NSFontDescriptor.SystemDesign = switch th.design {
        case .serif: .serif
        case .rounded: .rounded
        case .monospaced: .monospaced
        default: .default
        }
        return font.fontDescriptor.withDesign(design).flatMap { NSFont(descriptor: $0, size: size) } ?? font
    }

    func draw(_ gc: inout GraphicsContext) {
        let t = date.timeIntervalSinceReferenceDate
        let dt = min(0.1, max(0, t - (memory.lastTime ?? t)))
        memory.lastTime = t
        memory.phase += dt * s.rotation
        memory.targets = []
        let focus = self.focus
        let focusedHarnesses = focus.map { f in Set(input.sessions.filter { f.contains($0.id) }.map(\.harness.id)) }
        let focusedModels = focus.map { f in Set(input.sessions.filter { f.contains($0.id) }.map(\.model.rawValue)) }
        // A still frame (render, first preview frame) shows the scene settled, mid-rotation.
        let phase = memory.phase + 40

        let center = CGPoint(x: size.width / 2, y: size.height / 2 - size.height * 0.015)
        let R = min(size.width, size.height) * 0.45
        let reveal = input.shownAt.map { min(1, max(0, date.timeIntervalSince($0) / 2.4)) } ?? 1
        let ease = { (x: Double) in 1 - pow(1 - min(1, max(0, x)), 3) }
        // Each ring ignites a little after the one inside it.
        let stage = { (i: Double) in ease(reveal * 1.6 - i * 0.15) }

        let working = input.sessions.filter(\.working)
        let busy = !working.isEmpty
        let activeModels = Set(working.map(\.model))
        let heat = busy ? min(1, 0.55 + Double(working.count) * 0.09) : 0.25
        let coreRGB = (RGB.average(activeModels.map(tint))?.mix(th.core, 0.3) ?? th.core).mix(.white, 0.25)
        let unit = R / 36  // type and stroke scale

        if case .twinkle(let k) = input.layer {
            if let sky = input.sky { vaultSky(&gc, sky, t: t, alpha: 1, only: k) }
            return
        }
        backdrop(&gc, center: center, R: R, t: t, core: coreRGB, heat: heat, reveal: stage(0))
        themeLayer(&gc, center: center, R: R, t: t, alpha: stage(0))
        stars(&gc, center: center, t: t, phase: phase, alpha: stage(0))
        if input.layer == .base {
            captions(&gc, center: center, R: R, unit: unit, working: working, alpha: stage(4))
            if s.showLegend { legend(&gc, unit: unit, alpha: stage(4)) }
            return
        }
        dust(&gc, center: center, R: R, phase: phase, alpha: stage(0.5), heat: heat)

        // Ring radii
        let r1 = R * 0.34, r2 = R * 0.58, r3 = R * 0.81, r4 = R * 0.975
        // All rings turn the same way at slightly different speeds, so the light paths drift instead of tangling.
        let spin1 = phase * 0.9 * .pi / 180, spin2 = phase * 0.62 * .pi / 180, spin3 = phase * 0.42 * .pi / 180

        // Models: the core five always, anything else while it is in use.
        var models = ModelFamily.core
        if input.sessions.contains(where: { $0.model == .other }) { models.append(.other) }
        let modelNodes = models.enumerated().map { i, m -> RingNode in
            let a = -Double.pi / 2 + Double(i) / Double(models.count) * 2 * .pi + spin1
            let rr = r1 * (0.82 + 0.18 * stage(1))
            return RingNode(id: m.rawValue, angle: a, radius: rr, point: polar(center, rr, a), presence: stage(1), rgb: tint(m),
                            active: activeModels.contains(m))
        }

        // Harnesses: the big four always, others while they have sessions, your own last.
        let harnesses = AnyHarness.ring(sessions: input.sessions, disabled: s.disabledHarnesses)
        let harnessNodes = harnesses.enumerated().map { i, h -> RingNode in
            let a = -Double.pi / 2 + (Double(i) + 0.5) / Double(max(1, harnesses.count)) * 2 * .pi + spin2
            let rr = r2 * (0.86 + 0.14 * stage(2))
            let mine = working.filter { $0.harness == h }
            let rgb = RGB.average(Array(Set(mine.map(\.model))).map(tint)) ?? ink.mix(th.base, 0.3)
            return RingNode(id: h.id, angle: a, radius: rr, point: polar(center, rr, a), presence: stage(2), rgb: rgb, active: !mine.isEmpty)
        }

        let sessionNodes = layoutSessions(center: center, r: r3 * (0.9 + 0.1 * stage(3)), spin: spin3, dt: dt, presence: stage(3), order: harnesses)

        // Guides
        rings(&gc, center: center, radii: [r1, r2, r3], unit: unit, phase: phase, alpha: [stage(1), stage(2), stage(3)])
        hud(&gc, center: center, r: r4 * (0.94 + 0.06 * stage(4)), unit: unit, phase: phase, alpha: stage(4), busy: busy, working: working.count)

        // Light paths: session → harness → model → brain.
        var additive = gc
        additive.blendMode = .plusLighter
        for node in sessionNodes {
            guard let sess = memory.nodes[node.id]?.session,
                  let h = harnessNodes.first(where: { $0.id == sess.harness.id }) else { continue }
            connect(&additive, from: node, to: h, center: center, rgb: tint(sess.model), unit: unit, t: t,
                    strength: node.presence * (sess.working ? 1 : 0.25) * dim(focus?.contains(sess.id) ?? true) * (focus?.contains(sess.id) == true ? 1.6 : 1), flowing: sess.working, seed: pathSeed(node.id))
        }
        var pairs = Set<String>()
        for sess in input.sessions {
            let key = "\(sess.harness.id)|\(sess.model.rawValue)"
            guard !pairs.contains(key),
                  let h = harnessNodes.first(where: { $0.id == sess.harness.id }),
                  let m = modelNodes.first(where: { $0.id == sess.model.rawValue }) else { continue }
            pairs.insert(key)
            let live = input.sessions.contains { $0.working && $0.harness == sess.harness && $0.model == sess.model }
            connect(&additive, from: h, to: m, center: center, rgb: tint(sess.model), unit: unit, t: t,
                    strength: min(h.presence, m.presence) * (live ? 1 : 0.25)
                        * dim(focus.map { f in input.sessions.contains { f.contains($0.id) && $0.harness == sess.harness && $0.model == sess.model } } ?? true),
                    flowing: live, seed: Double(pairs.count) * 13)
        }
        let coreNode = RingNode(id: "core", angle: 0, radius: R * 0.17, point: center, presence: 1, rgb: coreRGB, active: true)
        for m in modelNodes where input.sessions.contains(where: { $0.model.rawValue == m.id }) {
            let live = m.active
            var target = coreNode
            target.angle = m.angle
            target.point = polar(center, R * 0.17, m.angle)
            connect(&additive, from: m, to: target, center: center, rgb: m.rgb, unit: unit, t: t,
                    strength: m.presence * (live ? 1 : 0.25) * dim(focusedModels?.contains(m.id) ?? true), flowing: live, seed: m.angle * 10, straight: true)
        }

        core(&gc, center: center, R: R, t: t, rgb: coreRGB, heat: heat, reveal: stage(0.3))

        memory.targets.append(.init(id: "core", point: center, radius: R * 0.2))
        for var n in modelNodes {
            n.presence *= dim(focusedModels?.contains(n.id) ?? true)
            modelNode(&gc, n, center: center, unit: unit, t: t, count: working.filter { $0.model.rawValue == n.id }.count)
            memory.targets.append(.init(id: "model:\(n.id)", point: n.point, radius: unit * 2.4))
        }
        for (i, var n) in harnessNodes.enumerated() {
            n.presence *= dim(focusedHarnesses?.contains(n.id) ?? true)
            harnessNode(&gc, n, harness: harnesses[i], center: center, unit: unit, t: t)
            memory.targets.append(.init(id: "harness:\(n.id)", point: n.point, radius: unit * 2.4))
        }
        for var n in sessionNodes {
            n.presence *= dim(focus?.contains(n.id) ?? true)
            sessionNode(&gc, n, center: center, unit: unit, t: t)
            memory.targets.append(.init(id: "session:\(n.id)", point: n.point, radius: unit * 2))
        }
        // A turning ring marks what you clicked; a fainter one what the pointer is over.
        for (id, strong) in [(input.selection, true), (input.hover, false)] {
            guard let id, id != input.selection || strong, let t0 = memory.targets.first(where: { $0.id == id }) else { continue }
            let r = id == "core" ? R * 0.26 : t0.radius * 0.95
            var ring = Path()
            ring.addArc(center: t0.point, radius: r, startAngle: .zero, endAngle: .degrees(360), clockwise: false)
            gc.stroke(ring, with: .color(ink.color(strong ? 0.75 : 0.35)),
                      style: StrokeStyle(lineWidth: max(1, unit * (strong ? 0.08 : 0.05)), dash: [unit * 0.5, unit * 0.35], dashPhase: t * unit * 0.8))
        }

        if let id = input.focus, let t0 = memory.targets.first(where: { $0.id == id }) {
            let r = id == "core" ? R * 0.26 : t0.radius * 0.95
            for (k, w) in [(1.0, 0.16), (1.22, 0.07)] {
                var ring = Path()
                ring.addArc(center: t0.point, radius: r * k, startAngle: .zero, endAngle: .degrees(360), clockwise: false)
                gc.stroke(ring, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: max(1.5, unit * w)))
            }
        }

        captions(&gc, center: center, R: R, unit: unit, working: working, alpha: stage(4))
        if s.showLegend { legend(&gc, unit: unit, alpha: stage(4)) }
        finish(&gc, center: center, R: R, t: t)
        memory.settled = true
    }

    // MARK: Layout

    private func polar(_ c: CGPoint, _ r: Double, _ a: Double) -> CGPoint {
        CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
    }

    /// Spreads sessions evenly; new ones fade in, finished ones fade out, and everyone glides to their new slot.
    private func layoutSessions(center: CGPoint, r: Double, spin: Double, dt: Double, presence: Double, order: [AnyHarness]) -> [RingNode] {
        // Grouped in the harness ring's order, so each group starts out beside its harness.
        let rank = { (h: AnyHarness) in order.firstIndex(of: h) ?? 99 }
        let shown = Array(input.sessions.sorted { (rank($0.harness), $0.title) < (rank($1.harness), $1.title) }.prefix(18))
        let ids = Set(shown.map(\.id))
        let k = 1 - exp(-dt * 2.2)
        for (i, sess) in shown.enumerated() {
            let slot = -Double.pi / 2 + (Double(i) + 0.5) / Double(max(1, shown.count)) * 2 * .pi
            if var n = memory.nodes[sess.id] {
                var d = (slot - n.slot).truncatingRemainder(dividingBy: 2 * .pi)
                if d > .pi { d -= 2 * .pi }
                if d < -.pi { d += 2 * .pi }
                n.slot += memory.settled ? d * k : d
                n.presence = memory.settled ? min(1, n.presence + dt / 1.2) : 1
                n.session = sess
                memory.nodes[sess.id] = n
            } else {
                memory.nodes[sess.id] = .init(slot: slot, presence: memory.settled ? 0 : 1, session: sess)
            }
        }
        for (id, var n) in memory.nodes where !ids.contains(id) {
            n.presence -= dt / 1.5
            if n.presence <= 0 { memory.nodes[id] = nil } else { memory.nodes[id] = n }
        }
        return memory.nodes.map { id, n in
            let a = n.slot + spin
            let sess = n.session!
            return RingNode(id: id, angle: a, radius: r, point: polar(center, r, a), presence: n.presence * presence,
                            rgb: sess.working ? tint(sess.model) : ink.mix(th.base, 0.45), active: sess.working)
        }
    }

    // MARK: Theme layers

    /// Each theme's signature: parchment, sunbeams, a light grid floor, light shafts, aurora curtains or a snowy Christmas night.
    private func themeLayer(_ gc: inout GraphicsContext, center: CGPoint, R: Double, t: Double, alpha: Double) {
        guard alpha > 0 else { return }
        let w = size.width, h = size.height
        var add = gc
        add.blendMode = .plusLighter
        switch th.layer {
        case .none:
            break

        case .parchment:
            // Warm edges, like an old page lit by candles, and faint compass lines under the rings.
            gc.fill(Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(Gradient(stops: [.init(color: .clear, location: 0.35), .init(color: RGB(hex: "5A3A14").color(0.32 * alpha), location: 1)]),
                                          center: center, startRadius: 0, endRadius: hypot(w, h) / 2))
            var lines = Path()
            for i in 0..<16 {
                let a = Double(i) / 16 * 2 * .pi + t * 0.004
                lines.move(to: polar(center, R * 1.02, a)); lines.addLine(to: polar(center, hypot(w, h), a))
            }
            gc.stroke(lines, with: .color(ink.color(0.035 * alpha)), lineWidth: 0.7)
            for r in [R * 1.1, R * 1.13] {
                gc.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                          with: .color(th.core.color(0.06 * alpha)), lineWidth: 0.8)
            }

        case .canopy, .rays:
            // Shafts of light from above, swaying slowly: sunbeams through leaves, or sunlight into deep water.
            let ocean = th.layer == .rays
            let count = ocean ? 7 : 5
            for i in 0..<count {
                let f = Double(i) / Double(count - 1)
                let sway = sin(t * (ocean ? 0.11 : 0.07) + Double(i) * 1.9) * w * 0.04
                let x0 = w * (0.1 + 0.8 * f) + sway
                let tilt = (ocean ? 0.12 : 0.25) * w * (f - 0.5) + w * 0.06
                let top = w * (ocean ? 0.025 : 0.035), bottom = w * (ocean ? 0.09 : 0.12)
                var beam = Path()
                beam.move(to: CGPoint(x: x0 - top, y: -10)); beam.addLine(to: CGPoint(x: x0 + top, y: -10))
                beam.addLine(to: CGPoint(x: x0 + tilt + bottom, y: h)); beam.addLine(to: CGPoint(x: x0 + tilt - bottom, y: h))
                beam.closeSubpath()
                let pulse = 0.6 + 0.4 * sin(t * 0.23 + Double(i) * 2.3)
                let tone = ocean ? RGB(hex: "7FD8FF") : th.core
                add.fill(beam, with: .linearGradient(Gradient(colors: [tone.color(0.09 * pulse * alpha), tone.color(0.025 * pulse * alpha), tone.color(0)]),
                                                     startPoint: CGPoint(x: x0, y: 0), endPoint: CGPoint(x: x0 + tilt, y: h * 0.85)))
            }

        case .grid:
            // A glowing floor running to the horizon, with lines sliding towards you.
            let horizon = h * 0.6
            let vp = CGPoint(x: w / 2, y: horizon)
            var floor = Path()
            for i in -24...24 {
                let x = w / 2 + Double(i) * w * 0.07
                floor.move(to: vp); floor.addLine(to: CGPoint(x: w / 2 + (x - w / 2) * 3, y: h * 1.2))
            }
            let scroll = (t * 0.25).truncatingRemainder(dividingBy: 1)
            for k in 0..<16 {
                let f = (Double(k) + scroll) / 16
                let y = horizon + (h - horizon) * 1.2 * f * f
                floor.move(to: CGPoint(x: 0, y: y)); floor.addLine(to: CGPoint(x: w, y: y))
            }
            var g = add
            g.clip(to: Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)))
            g.stroke(floor, with: .linearGradient(Gradient(colors: [th.core.color(0), th.core.color(0.16 * alpha)]),
                                                  startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: h)), lineWidth: max(0.8, w / 1600))
            add.fill(Path(CGRect(x: 0, y: horizon - h * 0.08, width: w, height: h * 0.16)),
                     with: .linearGradient(Gradient(colors: [.clear, th.core.color(0.07 * alpha), .clear]),
                                           startPoint: CGPoint(x: 0, y: horizon - h * 0.08), endPoint: CGPoint(x: 0, y: horizon + h * 0.08)))
            // Faint scanlines over everything.
            var scan = Path()
            for y in stride(from: 0.0, to: h, by: max(3, h / 300)) { scan.move(to: CGPoint(x: 0, y: y)); scan.addLine(to: CGPoint(x: w, y: y)) }
            gc.stroke(scan, with: .color(.black.opacity(0.18 * alpha)), lineWidth: 0.6)

        case .aurora:
            // Curtains of light hanging over the top of the screen, rippling sideways.
            let step = max(1, w / 420)
            for (k, (lo, hi)) in [(RGB(hex: "4DFFB0"), RGB(hex: "7A5CFF")), (RGB(hex: "5CFFD8"), RGB(hex: "FF6FB5"))].enumerated() {
                let kk = Double(k)
                for x in stride(from: 0.0, to: w, by: step) {
                    let base = h * (0.3 + 0.1 * kk) + sin(x * 0.0035 + t * 0.12 + kk * 2) * h * 0.06 + sin(x * 0.011 - t * 0.21) * h * 0.025
                    let height = h * (0.26 + 0.1 * sin(x * 0.006 + t * 0.09 + kk))
                    let glow = pow(0.5 + 0.5 * sin(x * 0.012 + t * 0.35 + kk * 3), 1.4) * (0.65 + 0.35 * sin(x * 0.003 - t * 0.05))
                    guard glow > 0.03 else { continue }
                    let rect = CGRect(x: x, y: base - height, width: step + 0.5, height: height)
                    add.fill(Path(rect), with: .linearGradient(Gradient(colors: [hi.color(0), hi.color(0.13 * glow * alpha), lo.color(0.4 * glow * alpha), lo.color(0)]),
                                                               startPoint: CGPoint(x: x, y: base - height), endPoint: CGPoint(x: x, y: base + h * 0.01)))
                }
            }

        case .christmas:
            christmasNight(&gc, t: t, alpha: alpha)
        }
    }

    /// Snowy hills with decorated firs at both sides, clear of the rings and the legend, and fairy lights along the top.
    private func christmasNight(_ gc: inout GraphicsContext, t: Double, alpha: Double) {
        let w = size.width, h = size.height
        let bulbs = [RGB(hex: "FF5A4F"), RGB(hex: "FFC85A"), RGB(hex: "55DB82"), RGB(hex: "7DB8FF")]
        // Every light is sorted by colour and twinkle, so they cost a few fills however many there are.
        let beats = 3
        var halos = [Path](repeating: Path(), count: bulbs.count * beats), dots = halos
        func light(_ p: CGPoint, _ r: Double, _ n: Int) {
            let k = (n % bulbs.count) * beats + (n / bulbs.count) % beats
            halos[k].addEllipse(in: CGRect(x: p.x - r * 2.6, y: p.y - r * 2.6, width: r * 5.2, height: r * 5.2))
            dots[k].addEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
        }

        // Two ridges, high at the sides and low in the middle.
        func ridge(_ x: Double, _ back: Bool) -> Double {
            let side = pow(abs(x / w - 0.5) * 2, 1.6)
            return h * ((back ? 0.93 : 0.97) - (back ? 0.17 : 0.11) * side) + sin(x / w * (back ? 9 : 13) + (back ? 1 : 4)) * h * 0.008
        }
        func hill(_ back: Bool) {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: h))
            for i in 0...80 { let x = w * Double(i) / 80; p.addLine(to: CGPoint(x: x, y: ridge(x, back))) }
            p.addLine(to: CGPoint(x: w, y: h))
            p.closeSubpath()
            let snow = th.base.mix(RGB(hex: "A9C4E8"), back ? 0.2 : 0.28)
            gc.fill(p, with: .linearGradient(Gradient(colors: [snow.color(alpha), th.base.mix(snow, 0.35).color(alpha)]),
                                             startPoint: CGPoint(x: 0, y: h * 0.8), endPoint: CGPoint(x: 0, y: h)))
        }

        hill(true)
        // Across the width, height as a share of the screen.
        let firs: [(x: Double, tall: Double)] = [(0.035, 0.16), (0.2, 0.12), (0.1, 0.2), (0.8, 0.13), (0.965, 0.17), (0.9, 0.23)]
        for (i, fir) in firs.enumerated() {
            let x = fir.x * w, tall = fir.tall * h
            let foot = ridge(x, true) + h * 0.012, top = foot - tall
            let half = tall * 0.3
            var trunk = Path()
            trunk.addRect(CGRect(x: x - tall * 0.025, y: foot - tall * 0.1, width: tall * 0.05, height: tall * 0.12))
            gc.fill(trunk, with: .color(RGB(hex: "2A1B12").color(alpha)))
            // Four tiers of branches, each with a little snow on its edge.
            for tier in (0..<4).reversed() {
                let k = Double(tier)
                let y0 = top + tall * 0.19 * k, y1 = y0 + tall * 0.36, span = half * (0.4 + 0.2 * k)
                var branch = Path()
                branch.move(to: CGPoint(x: x, y: y0))
                branch.addQuadCurve(to: CGPoint(x: x + span, y: y1), control: CGPoint(x: x + span * 0.35, y: y0 + (y1 - y0) * 0.72))
                branch.addQuadCurve(to: CGPoint(x: x - span, y: y1), control: CGPoint(x: x, y: y1 + tall * 0.06))
                branch.addQuadCurve(to: CGPoint(x: x, y: y0), control: CGPoint(x: x - span * 0.35, y: y0 + (y1 - y0) * 0.72))
                gc.fill(branch, with: .linearGradient(Gradient(colors: [RGB(hex: "1C4A33").color(alpha), RGB(hex: "0A2219").color(alpha)]),
                                                      startPoint: CGPoint(x: x, y: y0), endPoint: CGPoint(x: x, y: y1)))
                gc.stroke(branch, with: .color(RGB(hex: "DCEBFF").color(0.2 * alpha)), lineWidth: max(0.5, tall * 0.004))
                // Lights hang along the lower edge of the tier.
                let count = 2 + tier
                for j in 0..<count {
                    let u = (Double(j) + 0.5) / Double(count) * 2 - 1
                    light(CGPoint(x: x + u * span * 0.82, y: y1 - tall * 0.02 + (1 - u * u) * tall * 0.02), tall * 0.011, i * 5 + tier * 3 + j)
                }
            }
            // The star on top.
            var star = Path()
            for j in 0..<10 {
                let p = polar(CGPoint(x: x, y: top), tall * (j % 2 == 0 ? 0.045 : 0.019), -.pi / 2 + Double(j) * .pi / 5)
                j == 0 ? star.move(to: p) : star.addLine(to: p)
            }
            star.closeSubpath()
            glow(&gc, CGPoint(x: x, y: top), tall * 0.16 * (0.9 + 0.1 * sin(t * 1.1 + Double(i))), th.core, 0.5 * alpha)
            gc.fill(star, with: .color(th.core.mix(.white, 0.35).color(alpha)))
        }
        hill(false)

        // Fairy lights in swags along the top edge, pinned up above the dial.
        let swags = 6, perSwag = 9
        var wire = Path()
        for i in 0...(swags * perSwag) {
            let u = Double(i % perSwag) / Double(perSwag)
            let p = CGPoint(x: w * Double(i) / Double(swags * perSwag), y: h * (0.004 + 0.03 * 4 * u * (1 - u)))
            i == 0 ? wire.move(to: p) : wire.addLine(to: p)
            light(CGPoint(x: p.x, y: p.y + h * 0.004), h * 0.0032, i)
        }
        gc.stroke(wire, with: .color(RGB(hex: "2E5A40").color(0.9 * alpha)), lineWidth: max(0.6, h * 0.0012))

        var add = gc
        add.blendMode = .plusLighter
        for (k, dot) in dots.enumerated() where !dot.isEmpty {
            let rgb = bulbs[k / beats]
            let twinkle = 0.72 + 0.28 * sin(t * (0.8 + Double(k % beats) * 0.3) + Double(k) * 1.9)
            add.fill(halos[k], with: .color(rgb.color(0.2 * twinkle * s.glow * alpha)))
            add.fill(dot, with: .color(rgb.mix(.white, 0.25).color(twinkle * alpha)))
        }
    }

    // MARK: Background

    private func backdrop(_ gc: inout GraphicsContext, center: CGPoint, R: Double, t: Double, core: RGB, heat: Double, reveal: Double) {
        let rect = CGRect(origin: .zero, size: size)
        let veil = s.backdrop == .frosted ? s.veil * 0.75 : s.veil
        gc.fill(Path(rect), with: .color(th.base.color(s.backdrop == .frosted ? veil : 1)))
        guard input.layer != .base else { return }
        var g = gc
        g.blendMode = .plusLighter
        // Slow nebulae, tinted by the models at work.
        let blobs: [(Double, Double, Double, RGB)] = [
            (0.0, 0.0, 1.25, core),
            (0.42 * sin(t * 0.021), 0.3 * cos(t * 0.017), 0.9, th.nebula[0]),
            (-0.5 * cos(t * 0.013), -0.25 * sin(t * 0.019), 0.85, th.nebula[1]),
            (0.55 * cos(t * 0.011 + 2), 0.4 * sin(t * 0.015 + 1), 0.7, core.mix(th.nebula[2], 0.6)),
        ]
        for (dx, dy, rad, rgb) in blobs {
            let p = CGPoint(x: center.x + dx * R, y: center.y + dy * R)
            let rr = rad * R * (0.9 + 0.1 * reveal)
            let a = (0.13 + 0.08 * heat) * reveal
            g.fill(Path(ellipseIn: CGRect(x: p.x - rr, y: p.y - rr, width: rr * 2, height: rr * 2)),
                   with: .radialGradient(Gradient(colors: [rgb.color(a), rgb.color(a * 0.35), rgb.color(0)]),
                                         center: p, startRadius: 0, endRadius: rr))
        }
    }

    private func stars(_ gc: inout GraphicsContext, center: CGPoint, t: Double, phase: Double, alpha: Double) {
        if let sky = input.sky { return vaultSky(&gc, sky, t: t, alpha: alpha) }
        guard s.particles > 0.01, input.layer == .all else { return }
        var g = gc
        g.blendMode = .plusLighter
        let span = max(size.width, size.height) * 1.2
        let count = Int(Double(SceneMemory.stars.count) * min(1, s.particles))
        for star in SceneMemory.stars.prefix(count) {
            // Stars turn very slowly around the centre, nearer ones a little faster.
            let a = phase * 0.004 * star.depth
            let x = (star.x - 0.5) * span, y = (star.y - 0.5) * span
            let p = CGPoint(x: center.x + x * cos(a) - y * sin(a), y: center.y + x * sin(a) + y * cos(a))
            guard p.x > -4, p.y > -4, p.x < size.width + 4, p.y < size.height + 4 else { continue }
            let tw = 0.45 + 0.55 * (0.5 + 0.5 * sin(t * (0.6 + star.depth) + star.phase))
            let sz = star.size * (size.width / 1600)
            g.fill(Path(ellipseIn: CGRect(x: p.x - sz / 2, y: p.y - sz / 2, width: sz, height: sz)),
                   with: .color(th.stars.color(0.55 * tw * star.depth * alpha)))
        }
    }

    /// The vault as a night sky: constellations per folder, linked notes joined by faint lines,
    /// the log as a Milky Way, and notes written in the last minutes flaring up.
    /// `only` draws just the stars of that twinkle phase, at full brightness (the website's twinkle layers).
    private func vaultSky(_ gc: inout GraphicsContext, _ sky: Sky, t: Double, alpha: Double, only: Int? = nil) {
        let h = size.height
        let sx = (size.width / 2) / 0.8
        let mid = CGPoint(x: size.width / 2, y: size.height / 2)
        func pos(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: mid.x + x * min(sx, h), y: mid.y + y * h) }
        let now = date
        let px = h / 1100
        var add = gc
        add.blendMode = .plusLighter

        // Constellation lines first, so stars sit on top.
        let starsOnly = only != nil, noStars = input.layer == .base
        var lines = Path()
        for (i, j) in sky.lines {
            let a = sky.stars[i], b = sky.stars[j]
            lines.move(to: pos(a.x, a.y)); lines.addLine(to: pos(b.x, b.y))
        }
        if !starsOnly { add.stroke(lines, with: .color(th.stars.color(0.075 * alpha)), lineWidth: max(0.5, px * 0.6)) }

        // Stars batched by group and twinkle phase: a handful of fills for thousands of notes.
        var batches: [Int: Path] = [:]
        var fresh: [(CGPoint, Double, String)] = []
        for star in sky.stars {
            let p = pos(star.x, star.y)
            guard p.x > -4, p.y > -4, p.x < size.width + 4, p.y < size.height + 4 else { continue }
            let age = now.timeIntervalSince(star.modified)
            if age < 900 { fresh.append((p, age, sky.groups[star.group].hex)) }
            let lift = age < 86_400 ? 1.6 : 1
            let r = star.size * px * lift
            let level = min(3, Int(star.brightness * lift * 4))
            let key = (star.group * 4 + star.twinkle) * 4 + level
            batches[key, default: Path()].addEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
        }
        for (key, path) in batches {
            let level = key % 4, tw = (key / 4) % 4, group = key / 16
            if noStars || (only.map { $0 != tw } ?? false) { continue }
            let twinkle = starsOnly ? 1 : 0.7 + 0.3 * sin(t * (0.7 + Double(tw) * 0.23) + Double(tw) * 1.7)
            let g = sky.groups[group]
            add.fill(path, with: .color(starTint(g.hex).mix(.white, 0.35).color((0.22 + 0.2 * Double(level)) * twinkle * alpha)))
        }

        // Notes written in the last quarter hour: a soft flare, pulsing while fresh.
        for (p, age, hex) in fresh where !noStars && !starsOnly {
            let k = 1 - age / 900
            let r = px * (10 + 14 * k) * (0.85 + 0.15 * sin(t * 2.4))
            add.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                     with: .radialGradient(Gradient(colors: [starTint(hex).mix(.white, 0.5).color(0.7 * k * alpha), starTint(hex).color(0)]),
                                           center: p, startRadius: 0, endRadius: r))
        }

        for (gi, g) in sky.groups.enumerated() {
            let id = "group:\(gi)"
            let p = pos(g.x, g.y)
            let r = g.band ? px * 60 : max(px * 40, g.radius * h * 1.3)
            memory.targets.append(.init(id: id, point: p, radius: r))
            if input.selection == id || input.hover == id {
                let strong = input.selection == id
                add.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                         with: .radialGradient(Gradient(colors: [starTint(g.hex).color((strong ? 0.16 : 0.08) * alpha), .clear]),
                                               center: p, startRadius: 0, endRadius: r))
            }
        }

        guard s.showLabels, !starsOnly else { return }
        for g in sky.groups {
            let p = g.band ? pos(g.x, g.y) : pos(g.x, g.y + g.radius + 0.03)
            let text = Text(b(g.name)).font(face(max(7, px * 9.5), weight: .semibold)).tracking(px * 2.6)
                .foregroundColor(starTint(g.hex).color(0.42 * alpha))
                + Text(b("  \(g.count)")).font(face(max(7, px * 9.5), weight: .regular).monospacedDigit())
                .foregroundColor(ink.color(0.24 * alpha))
            gc.draw(text, at: p, anchor: .center)
        }
    }

    private func dust(_ gc: inout GraphicsContext, center: CGPoint, R: Double, phase: Double, alpha: Double, heat: Double) {
        guard s.particles > 0.01 else { return }
        var g = gc
        g.blendMode = .plusLighter
        let count = Int(Double(SceneMemory.dust.count) * min(1.5, s.particles) / 1.5 * (0.6 + heat * 0.6))
        let motes = SceneMemory.dust.prefix(count)
        let w = size.width, h = size.height
        let tt = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)
        for d in motes {
            let sz = d.size * R / 600
            var p: CGPoint
            var a = 0.32 * alpha
            switch th.moteMotion {
            case .orbit:
                // Kepler-ish: inner motes orbit faster.
                let ang = d.a + phase * 0.03 * d.speed / pow(d.r, 1.5)
                let r = d.r * R * (1 + 0.02 * sin(phase * 0.05 + d.wobble))
                p = CGPoint(x: center.x + cos(ang) * r, y: center.y + sin(ang) * r * 0.98)
                a *= min(1, (d.r - 0.16) * 4)
            case .rise, .fall:
                // Embers and bubbles rise, data and snow fall, each swaying a little.
                let span = h * 1.15
                let travel = (tt * 0.018 * d.speed * h + d.r * span * 3.1).truncatingRemainder(dividingBy: span)
                let y = th.moteMotion == .rise ? h + h * 0.05 - travel : travel - h * 0.05
                p = CGPoint(x: (d.a / 6.283) * w + sin(tt * 0.4 * d.speed + d.wobble) * R * 0.03, y: y)
                a *= th.moteMotion == .rise ? 0.6 + 0.4 * sin(tt * 3 * d.speed + d.wobble) : 0.9
            case .drift:
                // Fireflies wander and blink.
                let bx = (d.a / 6.283) * w, by = (d.r * 3.7).truncatingRemainder(dividingBy: 1) * h
                p = CGPoint(x: bx + sin(tt * 0.21 * d.speed + d.wobble) * R * 0.08, y: by + cos(tt * 0.17 * d.speed + d.wobble * 2) * R * 0.06)
                let blink = max(0, sin(tt * 0.9 * d.speed + d.wobble * 3))
                a = alpha * pow(blink, 3)
                if a > 0.02 {
                    let gr = sz * 7
                    g.fill(Path(ellipseIn: CGRect(x: p.x - gr, y: p.y - gr, width: gr * 2, height: gr * 2)),
                           with: .radialGradient(Gradient(colors: [th.motes.color(0.35 * a), th.motes.color(0)]), center: p, startRadius: 0, endRadius: gr))
                }
            }
            g.fill(Path(ellipseIn: CGRect(x: p.x - sz, y: p.y - sz, width: sz * 2, height: sz * 2)), with: .color(th.motes.color(a)))
        }
    }

    // MARK: Rings

    private func rings(_ gc: inout GraphicsContext, center: CGPoint, radii: [Double], unit: Double, phase: Double, alpha: [Double]) {
        let names = ["MODELS", "HARNESSES", "SESSIONS"]
        for (i, r) in radii.enumerated() {
            let a = alpha[i]
            let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            gc.stroke(circle, with: .color(ink.color(0.07 * a)), lineWidth: max(0.5, unit * 0.05))
            // A lit arc sweeping round each ring, like a radar.
            let start = Angle(radians: phase * (i % 2 == 0 ? 0.02 : -0.016) + Double(i) * 2.1)
            var arc = Path()
            arc.addArc(center: center, radius: r, startAngle: start, endAngle: start + .degrees(70), clockwise: false)
            gc.stroke(arc, with: .conicGradient(Gradient(colors: [ink.color(0), ink.color(0.32 * a)]), center: center,
                                                angle: start), style: StrokeStyle(lineWidth: max(1, unit * 0.09), lineCap: .round))
            // Fine dashes just inside the ring.
            var dashes = Path()
            let rr = r - unit * 0.45
            dashes.addArc(center: center, radius: rr, startAngle: .zero, endAngle: .degrees(360), clockwise: false)
            gc.stroke(dashes, with: .color(ink.color(0.05 * a)),
                      style: StrokeStyle(lineWidth: unit * 0.12, dash: [unit * 0.06, unit * 1.1], dashPhase: phase * unit * 0.05))

            if s.showLabels {
                // Ring name written along the ring, upper left.
                curvedText(&gc, b(names[i]), center: center, radius: r + unit * 0.55, at: -2.25 + Double(i) * 0.05,
                           size: unit * 0.5, color: ink.color(0.34 * a), tracking: unit * 0.38)
            }
        }
    }

    private func hud(_ gc: inout GraphicsContext, center: CGPoint, r: Double, unit: Double, phase: Double, alpha: Double, busy: Bool, working: Int) {
        guard alpha > 0 else { return }
        let rot = -phase * 0.25 * .pi / 180
        var minor = Path(), major = Path()
        for i in 0..<180 {
            let a = Double(i) / 180 * 2 * .pi + rot
            let big = i % 15 == 0
            let len = big ? unit * 0.9 : unit * 0.35
            let p0 = polar(center, r, a), p1 = polar(center, r - len, a)
            if big { major.move(to: p0); major.addLine(to: p1) } else { minor.move(to: p0); minor.addLine(to: p1) }
        }
        gc.stroke(minor, with: .color(ink.color(0.11 * alpha)), lineWidth: max(0.5, unit * 0.05))
        gc.stroke(major, with: .color(ink.color(0.28 * alpha)), lineWidth: max(0.8, unit * 0.08))
        let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        gc.stroke(circle, with: .color(ink.color(0.09 * alpha)), lineWidth: max(0.5, unit * 0.05))

        // Telemetry written round the dial, turning with it.
        guard s.showLabels else { return }
        let status = busy ? "\(working) \(working == 1 ? "AGENT" : "AGENTS") WORKING" : "STANDING BY"
        let line = "AGENTSHADE   ·   \(status)   ·   SCREEN PROTECTED   ·   "
        curvedText(&gc, b(line + line), center: center, radius: r + unit * 0.75, at: rot - 1.2, size: unit * 0.46,
                   color: ink.color(0.3 * alpha), tracking: unit * 0.34, maxArc: 2 * .pi * 0.92, turning: memory.dialText)
    }

    /// Draws text along a circle, centred on angle `at`, reading clockwise. Text whose angle changes every frame passes `turning`.
    private func curvedText(_ gc: inout GraphicsContext, _ text: String, center: CGPoint, radius: Double, at: Double, size: Double,
                            color: Color, tracking: Double, maxArc: Double = .pi, turning: TurningText? = nil) {
        let font = face(size, weight: .semibold)
        let room = CGSize(width: 200, height: 200)
        if let turning, let line = turning.shape(.init(text: text, font: outlineFace(size, weight: .semibold), radius: radius, tracking: tracking, maxArc: maxArc),
                                                 measure: { ch in
                                                     let r = gc.resolve(Text(String(ch)).font(font))
                                                     return (r.measure(in: room), r.firstBaseline(in: room))
                                                 }) {
            var c = gc
            c.translateBy(x: center.x, y: center.y)
            c.rotate(by: .radians(at))
            c.fill(line, with: .color(color))
            return
        }
        let glyphs = text.map { ch -> (GraphicsContext.ResolvedText, Double) in
            let r = gc.resolve(Text(String(ch)).font(font).foregroundColor(color))
            return (r, r.measure(in: room).width + tracking)
        }
        for (offset, (g, _)) in zip(TurningText.angles(widths: glyphs.map(\.1), radius: radius, maxArc: maxArc), glyphs) {
            let mid = at + offset
            var c = gc
            c.translateBy(x: center.x + cos(mid) * radius, y: center.y + sin(mid) * radius)
            c.rotate(by: .radians(mid + .pi / 2))
            c.draw(g, at: .zero, anchor: .center)
        }
    }

    // MARK: Connections

    /// A light path between two nodes that curves along the space between rings, with pulses flowing inward.
    private func connect(_ gc: inout GraphicsContext, from: RingNode, to: RingNode, center: CGPoint, rgb: RGB, unit: Double, t: Double,
                         strength: Double, flowing: Bool, seed: Double, straight: Bool = false) {
        guard strength > 0.01 else { return }
        var d = (to.angle - from.angle).truncatingRemainder(dividingBy: 2 * .pi)
        if d > .pi { d -= 2 * .pi }
        if d < -.pi { d += 2 * .pi }
        let steps = straight ? 2 : 36
        var pts: [CGPoint] = []
        if straight {
            pts = [from.point, to.point]
        } else if th.paths == .circuit {
            // Like a light trail: straight out, along the ring between, straight in, with hard corners.
            let mid = (from.radius + to.radius) / 2
            pts.append(from.point)
            pts.append(polar(center, mid, from.angle))
            let n = max(2, Int(abs(d) * 18))
            for i in 1...n { pts.append(polar(center, mid, from.angle + d * Double(i) / Double(n))) }
            pts.append(to.point)
        } else {
            for i in 0...steps {
                let u = Double(i) / Double(steps)
                // Ease the turn so the path leaves and arrives radially.
                let e = u * u * (3 - 2 * u)
                let a = from.angle + d * e
                var r = from.radius + (to.radius - from.radius) * u
                // Vines and tentacles: a gentle wave, still at both ends.
                if th.paths == .vine { r += sin(u * .pi * 5 + seed + t * 0.6) * unit * 0.45 * sin(u * .pi) }
                pts.append(polar(center, r, a))
            }
        }
        var path = Path()
        path.addLines(pts)
        let g = s.glow
        gc.stroke(path, with: .color(rgb.color(0.07 * strength * g)), style: StrokeStyle(lineWidth: unit * 0.55, lineCap: .round, lineJoin: th.paths == .circuit ? .miter : .round))
        gc.stroke(path, with: .color(rgb.color(0.16 * strength * g)), style: StrokeStyle(lineWidth: unit * 0.2, lineCap: .round, lineJoin: .round))
        gc.stroke(path, with: .color(rgb.mix(.white, 0.4).color(0.55 * strength)), style: StrokeStyle(lineWidth: max(0.7, unit * 0.045), lineCap: .round))

        guard flowing else { return }
        // Pulses travel inward along the path.
        for k in 0..<3 {
            let u = ((t * 0.32 + seed * 0.137 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
            let pos = pointOn(pts, u)
            let fade = sin(u * .pi)
            let rr = unit * 0.55 * g
            gc.fill(Path(ellipseIn: CGRect(x: pos.x - rr, y: pos.y - rr, width: rr * 2, height: rr * 2)),
                    with: .radialGradient(Gradient(colors: [rgb.mix(.white, 0.6).color(0.9 * fade * strength), rgb.color(0)]),
                                          center: pos, startRadius: 0, endRadius: rr))
        }
    }

    private func pointOn(_ pts: [CGPoint], _ u: Double) -> CGPoint {
        guard pts.count > 1 else { return pts.first ?? .zero }
        let f = u * Double(pts.count - 1)
        let i = min(pts.count - 2, Int(f))
        let w = f - Double(i)
        return CGPoint(x: pts[i].x + (pts[i + 1].x - pts[i].x) * w, y: pts[i].y + (pts[i + 1].y - pts[i].y) * w)
    }

    // MARK: The brain

    private func core(_ gc: inout GraphicsContext, center: CGPoint, R: Double, t: Double, rgb: RGB, heat: Double, reveal: Double) {
        guard reveal > 0 else { return }
        let g = s.glow
        let breath = 0.5 + 0.5 * sin(t * (0.9 + heat * 0.9))
        var add = gc
        add.blendMode = .plusLighter

        // Bloom
        for (rad, a) in [(0.62, 0.13), (0.3, 0.2), (0.12, 0.34)] {
            let rr = R * rad * (0.92 + 0.08 * breath) * (0.6 + 0.4 * reveal)
            add.fill(Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                     with: .radialGradient(Gradient(colors: [rgb.mix(.white, 0.3).color(a * g * reveal * (0.7 + 0.3 * heat)), rgb.color(a * 0.3 * g * reveal), rgb.color(0)]),
                                           center: center, startRadius: 0, endRadius: rr))
        }

        // A dense, slowly turning cluster of stars: the intelligence at the centre.
        let rs = R * 0.21 * (0.7 + 0.3 * reveal)
        let yaw = t * 0.12, tilt = 0.42 + 0.08 * sin(t * 0.05)
        let px = R / 600
        var layers = [Path(), Path(), Path()]
        var flares: [CGPoint] = []
        let beat = Int(t * 2.5)
        for (n, star) in SceneMemory.cluster.enumerated() {
            let p = star.p
            let x = p.x * cos(yaw) + p.z * sin(yaw)
            let z0 = -p.x * sin(yaw) + p.z * cos(yaw)
            let y = p.y * cos(tilt) - z0 * sin(tilt)
            let z = (p.y * sin(tilt) + z0 * cos(tilt) + 1) / 2
            let q = CGPoint(x: center.x + x * rs, y: center.y + y * rs)
            let r = star.size * px * (0.6 + z * 0.8)
            layers[min(2, Int(z * 3))].addEllipse(in: CGRect(x: q.x - r, y: q.y - r, width: r * 2, height: r * 2))
            // A few stars flare each beat, faster when more agents work.
            if (n &* 2_654_435_761 &+ beat &* 40_503) % max(9, Int(60 - heat * 40)) == 0 { flares.append(q) }
        }
        for (i, path) in layers.enumerated() {
            add.fill(path, with: .color(rgb.mix(.white, 0.45 + 0.2 * Double(i)).color((0.28 + 0.3 * Double(i)) * reveal)))
        }
        let phaseInBeat = t * 2.5 - Double(beat)
        for q in flares {
            let fr = px * 9 * g * sin(phaseInBeat * .pi)
            add.fill(Path(ellipseIn: CGRect(x: q.x - fr, y: q.y - fr, width: fr * 2, height: fr * 2)),
                     with: .radialGradient(Gradient(colors: [RGB.white.color(0.85 * reveal), rgb.color(0)]), center: q, startRadius: 0, endRadius: fr))
        }

        // Orbiting arcs hugging the cluster
        for (i, (rad, speed, span)) in [(1.12, 0.5, 110.0), (1.24, -0.33, 70.0), (1.36, 0.21, 150.0)].enumerated() {
            let start = Angle(radians: t * speed + Double(i) * 2)
            var arc = Path()
            arc.addArc(center: center, radius: rs * rad, startAngle: start, endAngle: start + .degrees(span), clockwise: false)
            add.stroke(arc, with: .color(rgb.mix(.white, 0.5).color(0.3 * reveal)), style: StrokeStyle(lineWidth: max(0.8, R / 700), lineCap: .round))
        }
    }

    // MARK: Nodes

    private func glow(_ gc: inout GraphicsContext, _ p: CGPoint, _ r: Double, _ rgb: RGB, _ a: Double) {
        var add = gc
        add.blendMode = .plusLighter
        add.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                 with: .radialGradient(Gradient(colors: [rgb.color(a), rgb.color(a * 0.25), rgb.color(0)]), center: p, startRadius: 0, endRadius: r))
    }

    /// A label pushed outward from the centre along the node's direction.
    private func label(_ gc: inout GraphicsContext, _ text: String, sub: String?, at p: CGPoint, angle: Double, offset: Double,
                       unit: Double, color: Color, subColor: Color, size: Double) {
        guard s.showLabels else { return }
        let dir = CGPoint(x: cos(angle), y: sin(angle))
        let anchor = UnitPoint(x: 0.5 - dir.x * 0.5, y: 0.5 - dir.y * 0.5)
        let pos = CGPoint(x: p.x + dir.x * offset, y: p.y + dir.y * offset)
        var title = Text(b(text.uppercased())).font(face(size, weight: .semibold)).tracking(size * 0.16).foregroundColor(color)
        if let sub, s.showActivity {
            title = title + Text("\n" + b(sub)).font(face(size * 0.86, weight: .regular)).foregroundColor(subColor)
        }
        let resolved = gc.resolve(title)
        gc.draw(resolved, at: pos, anchor: anchor)
    }

    private func modelNode(_ gc: inout GraphicsContext, _ n: RingNode, center: CGPoint, unit: Double, t: Double, count: Int) {
        let a = n.presence
        guard a > 0 else { return }
        let lit = n.active ? 1.0 : 0.32
        let pulse = n.active ? 0.85 + 0.15 * sin(t * 2.2 + n.angle * 3) : 1
        glow(&gc, n.point, unit * 2.6 * s.glow * pulse, n.rgb, 0.55 * lit * a)
        let r = unit * 0.62
        gc.fill(Path(ellipseIn: CGRect(x: n.point.x - r, y: n.point.y - r, width: r * 2, height: r * 2)),
                with: .radialGradient(Gradient(colors: [n.rgb.mix(.white, 0.7).color(a * (0.5 + 0.5 * lit)), n.rgb.color(a * lit)]),
                                      center: n.point, startRadius: 0, endRadius: r))
        let ring = unit * 1.15
        gc.stroke(Path(ellipseIn: CGRect(x: n.point.x - ring, y: n.point.y - ring, width: ring * 2, height: ring * 2)),
                  with: .color(n.rgb.color(0.55 * a * lit)), lineWidth: max(0.6, unit * 0.06))
        if n.active {
            // An orbiting spark per busy session.
            for i in 0..<min(count, 6) {
                let sa = t * 1.4 + Double(i) / Double(max(1, count)) * 2 * .pi
                let sp = polar(n.point, ring, sa)
                glow(&gc, sp, unit * 0.32, n.rgb.mix(.white, 0.5), 0.9 * a)
            }
        }
        let name = ModelFamily(rawValue: n.id)?.name ?? n.id
        label(&gc, name, sub: count > 0 ? "\(count) working" : nil, at: n.point, angle: n.angle, offset: unit * 1.7, unit: unit,
              color: ink.color((0.4 + 0.5 * lit) * a), subColor: n.rgb.color(0.85 * a), size: unit * 0.56)
    }

    private func harnessNode(_ gc: inout GraphicsContext, _ n: RingNode, harness: AnyHarness, center: CGPoint, unit: Double, t: Double) {
        let a = n.presence
        guard a > 0 else { return }
        let lit = n.active ? 1.0 : 0.35
        if n.active { glow(&gc, n.point, unit * 3 * s.glow, n.rgb, 0.4 * a) }
        let r = unit * 1.35
        // Hexagonal plate
        var hex = Path()
        for i in 0..<6 {
            let ang = Double(i) / 6 * 2 * .pi + n.angle
            let p = polar(n.point, r, ang)
            i == 0 ? hex.move(to: p) : hex.addLine(to: p)
        }
        hex.closeSubpath()
        gc.fill(hex, with: .color(th.plate.color(0.85 * a)))
        gc.stroke(hex, with: .linearGradient(Gradient(colors: [n.rgb.mix(.white, 0.5).color(0.9 * a * lit), n.rgb.color(0.35 * a * lit)]),
                                             startPoint: CGPoint(x: n.point.x - r, y: n.point.y - r), endPoint: CGPoint(x: n.point.x + r, y: n.point.y + r)),
                  lineWidth: max(0.8, unit * 0.08))
        var icon = gc.resolve(Image(systemName: harness.symbol))
        icon.shading = .color(ink.color((0.45 + 0.55 * lit) * a))
        let side = unit * 1.05
        let asp = icon.size.width / max(1, icon.size.height)
        let w = asp >= 1 ? side : side * asp, h = asp >= 1 ? side / asp : side
        gc.draw(icon, in: CGRect(x: n.point.x - w / 2, y: n.point.y - h / 2, width: w, height: h))
        let working = input.sessions.filter { $0.working && $0.harness == harness }.count
        label(&gc, harness.name, sub: working > 0 ? "\(working) \(working == 1 ? "session" : "sessions")" : nil, at: n.point, angle: n.angle,
              offset: unit * 1.9, unit: unit, color: ink.color((0.42 + 0.5 * lit) * a), subColor: n.rgb.color(0.85 * a), size: unit * 0.54)
    }

    private func sessionNode(_ gc: inout GraphicsContext, _ n: RingNode, center: CGPoint, unit: Double, t: Double) {
        let a = n.presence
        guard a > 0, let sess = memory.nodes[n.id]?.session else { return }
        let lit = n.active ? 1.0 : 0.4
        if n.active { glow(&gc, n.point, unit * 1.6 * s.glow * (0.85 + 0.15 * sin(t * 3 + n.angle * 5)), n.rgb, 0.6 * a) }
        let r = unit * 0.36
        var diamond = Path()
        for i in 0..<4 {
            let ang = Double(i) / 4 * 2 * .pi + n.angle
            let p = polar(n.point, r * (i % 2 == 0 ? 1.4 : 1), ang)
            i == 0 ? diamond.move(to: p) : diamond.addLine(to: p)
        }
        diamond.closeSubpath()
        gc.fill(diamond, with: .color(n.rgb.mix(.white, 0.45).color(a * (0.4 + 0.6 * lit))))
        let sub = sess.working ? (sess.activity ?? "thinking") : "done"
        label(&gc, sess.title, sub: sub, at: n.point, angle: n.angle, offset: unit * 1.0, unit: unit,
              color: ink.color((0.4 + 0.5 * lit) * a), subColor: n.rgb.mix(.white, 0.2).color(0.8 * a), size: unit * 0.48)
    }

    // MARK: Words

    private func captions(_ gc: inout GraphicsContext, center: CGPoint, R: Double, unit: Double, working: [AgentSession], alpha: Double) {
        guard alpha > 0 else { return }
        let bottom = size.height - max(unit * 2.2, size.height * 0.05)
        let busy = !working.isEmpty
        let headline: String
        var detail: String
        if busy {
            headline = "AGENTS AT WORK"
            let harnesses = Set(working.map(\.harness)).count, models = Set(working.map(\.model)).count
            detail = "\(working.count) \(working.count == 1 ? "session" : "sessions")  ·  \(harnesses) \(harnesses == 1 ? "harness" : "harnesses")  ·  \(models) \(models == 1 ? "model" : "models")"
            if let since = input.busySince { detail += "  ·  " + elapsed(date.timeIntervalSince(since)) }
        } else if let done = input.lastFinished {
            headline = "ALL DONE"
            detail = "Finished at " + done.formatted(date: .omitted, time: .shortened)
        } else {
            headline = "STANDING BY"
            detail = "No agents working right now"
        }
        let side = min(size.width, size.height)
        let big = side > 700 ? max(13, side * 0.018) : side * 0.02
        gc.draw(Text(b(headline)).font(face(big, weight: .light)).tracking(big * 0.55).foregroundColor(ink.color(0.88 * alpha)),
                at: CGPoint(x: size.width / 2, y: bottom - big * 2.1), anchor: .center)
        if input.layer != .base {
            gc.draw(Text(b(detail)).font(face(big * 0.62, weight: .regular).monospacedDigit()).tracking(big * 0.06)
                        .foregroundColor(ink.color(0.5 * alpha)),
                    at: CGPoint(x: size.width / 2, y: bottom - big * 0.6), anchor: .center)
        }
        if input.showHint {
            gc.draw(Text(input.hint).font(sys(big * 0.5)).tracking(big * 0.05)
                        .foregroundColor(ink.color(0.26 * alpha)),
                    at: CGPoint(x: size.width / 2, y: bottom + big * 0.6), anchor: .center)
        }
        if s.showClock {
            // Top left, clear of the dial.
            let x = max(unit * 2, size.width * 0.035)
            let y = max(unit * 2, size.height * 0.05, input.returnCorner == .topLeft ? ReturnCorner.strip : 0)
            if input.layer != .base {
                gc.draw(Text(date.formatted(date: .omitted, time: .shortened)).font(sys(big * 1.7, weight: .ultraLight).monospacedDigit())
                            .foregroundColor(ink.color(0.72 * alpha)),
                        at: CGPoint(x: x, y: y), anchor: .topLeading)
            }
            gc.draw(Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased()).font(sys(big * 0.46, weight: .medium))
                        .tracking(big * 0.2).foregroundColor(ink.color(0.36 * alpha)),
                    at: CGPoint(x: x + big * 0.1, y: y + big * 2.2), anchor: .topLeading)
        }
    }

    /// What the shapes mean, bottom left.
    private func legend(_ gc: inout GraphicsContext, unit: Double, alpha: Double) {
        guard alpha > 0 else { return }
        let side = min(size.width, size.height)
        let fs = side > 700 ? max(10, side * 0.0085) : side * 0.012
        let x = max(unit * 2, size.width * 0.035)
        var y = size.height - max(unit * 2, size.height * 0.05) - fs * 2 * 6.4
        let c = ink.mix(th.base, 0.2)
        var items: [(String, (inout GraphicsContext, CGPoint, Double) -> Void)] = [
            ("CORE  ·  the models' shared intelligence", { g, p, r in
                g.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                       with: .radialGradient(Gradient(colors: [ink.color(0.9), ink.color(0)]), center: p, startRadius: 0, endRadius: r)) }),
            ("MODEL  ·  lit while an agent uses it", { g, p, r in
                g.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.5, y: p.y - r * 0.5, width: r, height: r)), with: .color(tint(.claude).color())) }),
            ("HARNESS  ·  the app an agent runs in", { g, p, r in
                var hex = Path()
                for i in 0..<6 { let a = Double(i) / 6 * 2 * .pi; let q = CGPoint(x: p.x + cos(a) * r * 0.7, y: p.y + sin(a) * r * 0.7); i == 0 ? hex.move(to: q) : hex.addLine(to: q) }
                hex.closeSubpath()
                g.stroke(hex, with: .color(ink.color(0.8)), lineWidth: 1) }),
            ("SESSION  ·  one conversation, and what it is doing", { g, p, r in
                var d = Path()
                d.move(to: CGPoint(x: p.x, y: p.y - r * 0.6)); d.addLine(to: CGPoint(x: p.x + r * 0.42, y: p.y))
                d.addLine(to: CGPoint(x: p.x, y: p.y + r * 0.6)); d.addLine(to: CGPoint(x: p.x - r * 0.42, y: p.y)); d.closeSubpath()
                g.fill(d, with: .color(tint(.chatgpt).color())) }),
            ("LIGHT  ·  work flowing from session to model", { g, p, r in
                var l = Path(); l.move(to: CGPoint(x: p.x - r, y: p.y)); l.addLine(to: CGPoint(x: p.x + r, y: p.y))
                g.stroke(l, with: .color(tint(.gemini).color()), lineWidth: 1.4)
                g.fill(Path(ellipseIn: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4)), with: .color(.white)) }),
        ]
        if let sky = input.sky {
            items.append(("STAR  ·  a note in \(sky.name), \(sky.total.formatted()) in all; fresh ones flare", { g, p, r in
                g.fill(Path(ellipseIn: CGRect(x: p.x - 1.5, y: p.y - 1.5, width: 3, height: 3)), with: .color(ink.color(0.9)))
                var l = Path(); l.move(to: CGPoint(x: p.x - r, y: p.y + r * 0.5)); l.addLine(to: p)
                g.stroke(l, with: .color(ink.color(0.3)), lineWidth: 0.7) }))
        }
        if input.returnCorner == .bottomLeft {
            y = min(y, size.height - ReturnCorner.strip - fs * (2 * Double(items.count) - 1))
        }
        for (text, glyph) in items {
            var g = gc
            g.opacity = 0.75 * alpha
            glyph(&g, CGPoint(x: x + fs * 0.7, y: y), fs * 0.75)
            let parts = text.components(separatedBy: "  ·  ")
            let line = Text(parts[0]).font(sys(fs * 0.82, weight: .semibold)).tracking(fs * 0.18).foregroundColor(c.color(0.6 * alpha))
                + Text("   " + (parts.count > 1 ? parts[1] : "")).font(sys(fs * 0.9)).foregroundColor(c.color(0.38 * alpha))
            gc.draw(line, at: CGPoint(x: x + fs * 2, y: y), anchor: .leading)
            y += fs * 2
        }
    }

    private func elapsed(_ t: TimeInterval) -> String {
        let s = Int(max(0, t))
        return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }

    private func finish(_ gc: inout GraphicsContext, center: CGPoint, R: Double, t: Double) {
        let rect = CGRect(origin: .zero, size: size)
        let far = hypot(size.width, size.height) / 2
        gc.fill(Path(rect), with: .radialGradient(Gradient(stops: [.init(color: .clear, location: 0), .init(color: .clear, location: 0.5),
                                                                   .init(color: .black.opacity(0.75), location: 1)]),
                                                  center: center, startRadius: 0, endRadius: far))
        guard s.grain > 0.01 else { return }
        var g = gc
        g.blendMode = .overlay
        g.opacity = s.grain * 0.22
        let jitter = CGPoint(x: Double(Int(t * 24) % 7) * 23, y: Double(Int(t * 24) % 5) * 31)
        g.fill(Path(rect), with: .tiledImage(SceneMemory.grain, origin: jitter, scale: max(1, size.width / 1800)))
    }
}
