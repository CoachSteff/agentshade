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
    /// Draws the hint about returning to work; off in the Settings preview.
    var showHint = true
}

/// The overlay: a glowing brain inside rings of models, harnesses and sessions, all slowly turning.
struct SceneView: View {
    let input: SceneInput
    var paused = false
    var maxFPS: Double? = nil
    var fixedDate: Date? = nil
    @State private var memory = SceneMemory()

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
            SceneRenderer(input: input, memory: memory, date: date, size: size).draw(&gc)
        }
        .background(Color(hex: "03040A"))
    }
}

/// State carried between frames: smoothed node positions, fade-ins, rotation phases.
final class SceneMemory {
    struct Node { var slot: Double; var presence: Double; var session: AgentSession? }
    var nodes: [String: Node] = [:]
    var lastTime: Double?
    var phase: Double = 0
    var settled = false

    static let stars: [(x: Double, y: Double, size: Double, phase: Double, depth: Double)] = {
        var g = SeededRandom(seed: 7)
        return (0..<340).map { _ in (g.next(), g.next(), 0.4 + pow(g.next(), 3) * 1.8, g.next() * 6.28, 0.2 + g.next() * 0.8) }
    }()

    static let dust: [(r: Double, a: Double, size: Double, speed: Double, wobble: Double)] = {
        var g = SeededRandom(seed: 11)
        return (0..<220).map { _ in (0.16 + pow(g.next(), 0.8) * 1.0, g.next() * 6.283, 0.5 + g.next() * 1.6, 0.4 + g.next(), g.next() * 6.28) }
    }()

    /// Points on a sphere (Fibonacci lattice) and the short edges between them: the neural globe around the brain.
    static let neurons: (points: [SIMD3<Double>], edges: [(Int, Int)]) = {
        let n = 120
        var pts: [SIMD3<Double>] = []
        let golden = Double.pi * (3 - sqrt(5))
        var g = SeededRandom(seed: 3)
        for i in 0..<n {
            let y = 1 - (Double(i) / Double(n - 1)) * 2
            let r = sqrt(1 - y * y)
            let th = golden * Double(i)
            let jitter = 0.94 + g.next() * 0.1
            pts.append(SIMD3(cos(th) * r * jitter, y * jitter, sin(th) * r * jitter))
        }
        var edges: [(Int, Int)] = []
        for i in 0..<n {
            for j in (i + 1)..<n {
                let d = pts[i] - pts[j]
                if (d * d).sum() < 0.11 { edges.append((i, j)) }
            }
        }
        return (pts, edges)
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

    func draw(_ gc: inout GraphicsContext) {
        let t = date.timeIntervalSinceReferenceDate
        let dt = min(0.1, max(0, t - (memory.lastTime ?? t)))
        memory.lastTime = t
        memory.phase += dt * s.rotation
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
        let coreRGB = (RGB.average(activeModels.map(\.rgb)) ?? RGB(hex: "8FA8FF")).mix(.white, 0.25)
        let unit = R / 36  // type and stroke scale

        backdrop(&gc, center: center, R: R, t: t, core: coreRGB, heat: heat, reveal: stage(0))
        stars(&gc, center: center, t: t, phase: phase, alpha: stage(0))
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
            return RingNode(id: m.rawValue, angle: a, radius: rr, point: polar(center, rr, a), presence: stage(1), rgb: m.rgb,
                            active: activeModels.contains(m))
        }

        // Harnesses: the big four always, others while they have sessions.
        let disabled = Set(s.disabledHarnesses)
        var harnesses = [Harness.claudeCode, .codex, .craftAgents, .antigravity].filter { !disabled.contains($0) }
        for h in Harness.allCases where !harnesses.contains(h) && input.sessions.contains(where: { $0.harness == h }) { harnesses.append(h) }
        let harnessNodes = harnesses.enumerated().map { i, h -> RingNode in
            let a = -Double.pi / 2 + (Double(i) + 0.5) / Double(max(1, harnesses.count)) * 2 * .pi + spin2
            let rr = r2 * (0.86 + 0.14 * stage(2))
            let mine = working.filter { $0.harness == h }
            let rgb = RGB.average(Array(Set(mine.map(\.model))).map(\.rgb)) ?? RGB(hex: "AFC0E0")
            return RingNode(id: h.rawValue, angle: a, radius: rr, point: polar(center, rr, a), presence: stage(2), rgb: rgb, active: !mine.isEmpty)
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
                  let h = harnessNodes.first(where: { $0.id == sess.harness.rawValue }) else { continue }
            connect(&additive, from: node, to: h, center: center, rgb: sess.model.rgb, unit: unit, t: t,
                    strength: node.presence * (sess.working ? 1 : 0.25), flowing: sess.working, seed: Double(abs(node.id.hashValue % 97)))
        }
        var pairs = Set<String>()
        for sess in input.sessions {
            let key = "\(sess.harness.rawValue)|\(sess.model.rawValue)"
            guard !pairs.contains(key),
                  let h = harnessNodes.first(where: { $0.id == sess.harness.rawValue }),
                  let m = modelNodes.first(where: { $0.id == sess.model.rawValue }) else { continue }
            pairs.insert(key)
            let live = input.sessions.contains { $0.working && $0.harness == sess.harness && $0.model == sess.model }
            connect(&additive, from: h, to: m, center: center, rgb: sess.model.rgb, unit: unit, t: t,
                    strength: min(h.presence, m.presence) * (live ? 1 : 0.25), flowing: live, seed: Double(pairs.count) * 13)
        }
        let coreNode = RingNode(id: "core", angle: 0, radius: R * 0.17, point: center, presence: 1, rgb: coreRGB, active: true)
        for m in modelNodes where input.sessions.contains(where: { $0.model.rawValue == m.id }) {
            let live = m.active
            var target = coreNode
            target.angle = m.angle
            target.point = polar(center, R * 0.17, m.angle)
            connect(&additive, from: m, to: target, center: center, rgb: m.rgb, unit: unit, t: t,
                    strength: m.presence * (live ? 1 : 0.25), flowing: live, seed: m.angle * 10, straight: true)
        }

        core(&gc, center: center, R: R, t: t, rgb: coreRGB, heat: heat, reveal: stage(0.3))

        for n in modelNodes { modelNode(&gc, n, center: center, unit: unit, t: t, count: working.filter { $0.model.rawValue == n.id }.count) }
        for (i, n) in harnessNodes.enumerated() { harnessNode(&gc, n, harness: harnesses[i], center: center, unit: unit, t: t) }
        for n in sessionNodes { sessionNode(&gc, n, center: center, unit: unit, t: t) }

        captions(&gc, center: center, R: R, unit: unit, working: working, alpha: stage(4))
        finish(&gc, center: center, R: R, t: t)
        memory.settled = true
    }

    // MARK: Layout

    private func polar(_ c: CGPoint, _ r: Double, _ a: Double) -> CGPoint {
        CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
    }

    /// Spreads sessions evenly; new ones fade in, finished ones fade out, and everyone glides to their new slot.
    private func layoutSessions(center: CGPoint, r: Double, spin: Double, dt: Double, presence: Double, order: [Harness]) -> [RingNode] {
        // Grouped in the harness ring's order, so each group starts out beside its harness.
        let rank = { (h: Harness) in order.firstIndex(of: h) ?? 99 }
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
                            rgb: sess.working ? sess.model.rgb : RGB(hex: "7D8799"), active: sess.working)
        }
    }

    // MARK: Background

    private func backdrop(_ gc: inout GraphicsContext, center: CGPoint, R: Double, t: Double, core: RGB, heat: Double, reveal: Double) {
        let rect = CGRect(origin: .zero, size: size)
        let veil = s.backdrop == .frosted ? s.veil * 0.75 : s.veil
        gc.fill(Path(rect), with: .color(RGB(hex: "03040A").color(s.backdrop == .frosted ? veil : 1)))
        var g = gc
        g.blendMode = .plusLighter
        // Slow nebulae, tinted by the models at work.
        let blobs: [(Double, Double, Double, RGB)] = [
            (0.0, 0.0, 1.25, core),
            (0.42 * sin(t * 0.021), 0.3 * cos(t * 0.017), 0.9, RGB(hex: "3B2D8F")),
            (-0.5 * cos(t * 0.013), -0.25 * sin(t * 0.019), 0.85, RGB(hex: "0E4C7A")),
            (0.55 * cos(t * 0.011 + 2), 0.4 * sin(t * 0.015 + 1), 0.7, core.mix(RGB(hex: "5A1E6E"), 0.6)),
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
        guard s.particles > 0.01 else { return }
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
                   with: .color(.white.opacity(0.55 * tw * star.depth * alpha)))
        }
    }

    private func dust(_ gc: inout GraphicsContext, center: CGPoint, R: Double, phase: Double, alpha: Double, heat: Double) {
        guard s.particles > 0.01 else { return }
        var g = gc
        g.blendMode = .plusLighter
        let count = Int(Double(SceneMemory.dust.count) * min(1.5, s.particles) / 1.5 * (0.6 + heat * 0.6))
        for d in SceneMemory.dust.prefix(count) {
            // Kepler-ish: inner motes orbit faster.
            let a = d.a + phase * 0.03 * d.speed / pow(d.r, 1.5)
            let r = d.r * R * (1 + 0.02 * sin(phase * 0.05 + d.wobble))
            let p = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r * 0.98)
            let sz = d.size * R / 600
            let fade = min(1, (d.r - 0.16) * 4) * alpha
            g.fill(Path(ellipseIn: CGRect(x: p.x - sz, y: p.y - sz, width: sz * 2, height: sz * 2)),
                   with: .color(RGB(hex: "BFD4FF").color(0.32 * fade)))
        }
    }

    // MARK: Rings

    private func rings(_ gc: inout GraphicsContext, center: CGPoint, radii: [Double], unit: Double, phase: Double, alpha: [Double]) {
        let names = ["MODELS", "HARNESSES", "SESSIONS"]
        for (i, r) in radii.enumerated() {
            let a = alpha[i]
            let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            gc.stroke(circle, with: .color(.white.opacity(0.07 * a)), lineWidth: max(0.5, unit * 0.05))
            // A lit arc sweeping round each ring, like a radar.
            let start = Angle(radians: phase * (i % 2 == 0 ? 0.02 : -0.016) + Double(i) * 2.1)
            var arc = Path()
            arc.addArc(center: center, radius: r, startAngle: start, endAngle: start + .degrees(70), clockwise: false)
            gc.stroke(arc, with: .conicGradient(Gradient(colors: [.white.opacity(0), .white.opacity(0.32 * a)]), center: center,
                                                angle: start), style: StrokeStyle(lineWidth: max(1, unit * 0.09), lineCap: .round))
            // Fine dashes just inside the ring.
            var dashes = Path()
            let rr = r - unit * 0.45
            dashes.addArc(center: center, radius: rr, startAngle: .zero, endAngle: .degrees(360), clockwise: false)
            gc.stroke(dashes, with: .color(.white.opacity(0.05 * a)),
                      style: StrokeStyle(lineWidth: unit * 0.12, dash: [unit * 0.06, unit * 1.1], dashPhase: phase * unit * 0.05))

            if s.showLabels {
                // Ring name written along the ring, upper left.
                curvedText(&gc, names[i], center: center, radius: r + unit * 0.55, at: -2.25 + Double(i) * 0.05,
                           size: unit * 0.5, color: .white.opacity(0.34 * a), tracking: unit * 0.38)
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
        gc.stroke(minor, with: .color(.white.opacity(0.11 * alpha)), lineWidth: max(0.5, unit * 0.05))
        gc.stroke(major, with: .color(.white.opacity(0.28 * alpha)), lineWidth: max(0.8, unit * 0.08))
        let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        gc.stroke(circle, with: .color(.white.opacity(0.09 * alpha)), lineWidth: max(0.5, unit * 0.05))

        // Telemetry written round the dial, turning with it.
        guard s.showLabels else { return }
        let status = busy ? "\(working) \(working == 1 ? "AGENT" : "AGENTS") WORKING" : "STANDING BY"
        let line = "AGENTSHADE   ·   \(status)   ·   SCREEN PROTECTED   ·   "
        curvedText(&gc, line + line, center: center, radius: r + unit * 0.75, at: rot - 1.2, size: unit * 0.46,
                   color: .white.opacity(0.3 * alpha), tracking: unit * 0.34, maxArc: 2 * .pi * 0.92)
    }

    /// Draws text along a circle, centred on angle `at`, reading clockwise.
    private func curvedText(_ gc: inout GraphicsContext, _ text: String, center: CGPoint, radius: Double, at: Double, size: Double,
                            color: Color, tracking: Double, maxArc: Double = .pi) {
        let font = Font.system(size: size, weight: .semibold, design: .default)
        let glyphs = text.map { ch -> (GraphicsContext.ResolvedText, Double) in
            let r = gc.resolve(Text(String(ch)).font(font).foregroundColor(color))
            return (r, r.measure(in: CGSize(width: 200, height: 200)).width + tracking)
        }
        let total = glyphs.reduce(0) { $0 + $1.1 }
        let arc = min(maxArc, total / radius)
        var a = at - arc / 2
        for (g, w) in glyphs {
            let step = w / radius
            if a + step > at + arc / 2 + 0.001 { break }
            let mid = a + step / 2
            var c = gc
            c.translateBy(x: center.x + cos(mid) * radius, y: center.y + sin(mid) * radius)
            c.rotate(by: .radians(mid + .pi / 2))
            c.draw(g, at: .zero, anchor: .center)
            a += step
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
        for i in 0...steps {
            let u = Double(i) / Double(steps)
            // Ease the turn so the path leaves and arrives radially.
            let e = u * u * (3 - 2 * u)
            let a = from.angle + d * e
            let r = from.radius + (to.radius - from.radius) * u
            pts.append(straight ? (i == 0 ? from.point : to.point) : polar(center, r, a))
        }
        var path = Path()
        path.addLines(pts)
        let g = s.glow
        gc.stroke(path, with: .color(rgb.color(0.07 * strength * g)), style: StrokeStyle(lineWidth: unit * 0.55, lineCap: .round, lineJoin: .round))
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
        for (rad, a) in [(0.62, 0.13), (0.3, 0.17), (0.14, 0.2)] {
            let rr = R * rad * (0.92 + 0.08 * breath) * (0.6 + 0.4 * reveal)
            add.fill(Path(ellipseIn: CGRect(x: center.x - rr, y: center.y - rr, width: rr * 2, height: rr * 2)),
                     with: .radialGradient(Gradient(colors: [rgb.mix(.white, 0.3).color(a * g * reveal * (0.7 + 0.3 * heat)), rgb.color(a * 0.3 * g * reveal), rgb.color(0)]),
                                           center: center, startRadius: 0, endRadius: rr))
        }

        // Neural globe
        let rs = R * 0.2 * (0.7 + 0.3 * reveal)
        let yaw = t * 0.16, tilt = 0.38 + 0.08 * sin(t * 0.05)
        let (pts3, edges) = SceneMemory.neurons
        let proj: [(CGPoint, Double)] = pts3.map { p in
            let x = p.x * cos(yaw) + p.z * sin(yaw)
            let z0 = -p.x * sin(yaw) + p.z * cos(yaw)
            let y = p.y * cos(tilt) - z0 * sin(tilt)
            let z = p.y * sin(tilt) + z0 * cos(tilt)
            return (CGPoint(x: center.x + x * rs, y: center.y + y * rs), (z + 1) / 2)
        }
        let beat = Int(t * 3)
        var lines = Path()
        var bright = Path()
        for (n, (i, j)) in edges.enumerated() {
            let (a, za) = proj[i], (b, zb) = proj[j]
            if (za + zb) / 2 < 0.35 { lines.move(to: a); lines.addLine(to: b); continue }
            // A few synapses fire each beat.
            if (n &* 2_654_435_761 &+ beat &* 40_503) % 23 == 0 { bright.move(to: a); bright.addLine(to: b) }
            else { lines.move(to: a); lines.addLine(to: b) }
        }
        add.stroke(lines, with: .color(rgb.mix(.white, 0.5).color(0.16 * reveal)), lineWidth: max(0.5, R / 900))
        add.stroke(bright, with: .color(rgb.mix(.white, 0.7).color(0.75 * reveal * (0.4 + 0.6 * heat))), lineWidth: max(0.8, R / 500))
        for (p, z) in proj {
            let sz = (0.6 + z * 1.6) * R / 520
            add.fill(Path(ellipseIn: CGRect(x: p.x - sz, y: p.y - sz, width: sz * 2, height: sz * 2)),
                     with: .color(rgb.mix(.white, 0.6).color((0.15 + 0.7 * z) * reveal)))
        }

        // Orbiting arcs hugging the globe
        for (i, (rad, speed, span)) in [(1.18, 0.5, 110.0), (1.3, -0.33, 70.0), (1.42, 0.21, 150.0)].enumerated() {
            let start = Angle(radians: t * speed + Double(i) * 2)
            var arc = Path()
            arc.addArc(center: center, radius: rs * rad, startAngle: start, endAngle: start + .degrees(span), clockwise: false)
            add.stroke(arc, with: .color(rgb.mix(.white, 0.5).color(0.35 * reveal)), style: StrokeStyle(lineWidth: max(0.8, R / 700), lineCap: .round))
        }

        // The brain itself, with its own bloom.
        let side = R * 0.2 * (0.85 + 0.15 * reveal) * (1 + 0.025 * breath)
        var img = gc.resolve(Image(systemName: "brain"))
        let aspect = img.size.width / max(1, img.size.height)
        let box = CGRect(x: center.x - side * aspect / 2, y: center.y - side / 2, width: side * aspect, height: side)
        img.shading = .color(rgb.mix(.white, 0.55).color(1))
        add.drawLayer { layer in
            layer.addFilter(.blur(radius: R * 0.025 * g))
            layer.opacity = 0.7 * reveal
            layer.draw(img, in: box)
        }
        img.shading = .color(rgb.mix(.white, 0.8).color(0.9 * reveal))
        gc.draw(img, in: box)
        var hot = gc
        hot.blendMode = .plusLighter
        img.shading = .color(rgb.color(0.25 * reveal * (0.5 + 0.5 * breath)))
        hot.draw(img, in: box)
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
        var title = Text(text.uppercased()).font(.system(size: size, weight: .semibold)).tracking(size * 0.16).foregroundColor(color)
        if let sub, s.showActivity {
            title = title + Text("\n" + sub).font(.system(size: size * 0.86, weight: .regular)).foregroundColor(subColor)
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
              color: .white.opacity((0.4 + 0.5 * lit) * a), subColor: n.rgb.color(0.85 * a), size: unit * 0.56)
    }

    private func harnessNode(_ gc: inout GraphicsContext, _ n: RingNode, harness: Harness, center: CGPoint, unit: Double, t: Double) {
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
        gc.fill(hex, with: .color(RGB(hex: "0A0D18").color(0.85 * a)))
        gc.stroke(hex, with: .linearGradient(Gradient(colors: [n.rgb.mix(.white, 0.5).color(0.9 * a * lit), n.rgb.color(0.35 * a * lit)]),
                                             startPoint: CGPoint(x: n.point.x - r, y: n.point.y - r), endPoint: CGPoint(x: n.point.x + r, y: n.point.y + r)),
                  lineWidth: max(0.8, unit * 0.08))
        var icon = gc.resolve(Image(systemName: harness.symbol))
        icon.shading = .color(.white.opacity((0.45 + 0.55 * lit) * a))
        let side = unit * 1.05
        let asp = icon.size.width / max(1, icon.size.height)
        let w = asp >= 1 ? side : side * asp, h = asp >= 1 ? side / asp : side
        gc.draw(icon, in: CGRect(x: n.point.x - w / 2, y: n.point.y - h / 2, width: w, height: h))
        let working = input.sessions.filter { $0.working && $0.harness == harness }.count
        label(&gc, harness.name, sub: working > 0 ? "\(working) \(working == 1 ? "session" : "sessions")" : nil, at: n.point, angle: n.angle,
              offset: unit * 1.9, unit: unit, color: .white.opacity((0.42 + 0.5 * lit) * a), subColor: n.rgb.color(0.85 * a), size: unit * 0.54)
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
              color: .white.opacity((0.4 + 0.5 * lit) * a), subColor: n.rgb.mix(.white, 0.2).color(0.8 * a), size: unit * 0.48)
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
        gc.draw(Text(headline).font(.system(size: big, weight: .light)).tracking(big * 0.55).foregroundColor(.white.opacity(0.88 * alpha)),
                at: CGPoint(x: size.width / 2, y: bottom - big * 2.1), anchor: .center)
        gc.draw(Text(detail).font(.system(size: big * 0.62, weight: .regular).monospacedDigit()).tracking(big * 0.06)
                    .foregroundColor(.white.opacity(0.5 * alpha)),
                at: CGPoint(x: size.width / 2, y: bottom - big * 0.6), anchor: .center)
        if input.showHint {
            gc.draw(Text("Move the mouse or press a key to return").font(.system(size: big * 0.5)).tracking(big * 0.05)
                        .foregroundColor(.white.opacity(0.26 * alpha)),
                    at: CGPoint(x: size.width / 2, y: bottom + big * 0.6), anchor: .center)
        }
        if s.showClock {
            // Top left, clear of the dial.
            let x = max(unit * 2, size.width * 0.035), y = max(unit * 2, size.height * 0.05)
            gc.draw(Text(date.formatted(date: .omitted, time: .shortened)).font(.system(size: big * 1.7, weight: .ultraLight).monospacedDigit())
                        .foregroundColor(.white.opacity(0.72 * alpha)),
                    at: CGPoint(x: x, y: y), anchor: .topLeading)
            gc.draw(Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased()).font(.system(size: big * 0.46, weight: .medium))
                        .tracking(big * 0.2).foregroundColor(.white.opacity(0.36 * alpha)),
                    at: CGPoint(x: x + big * 0.1, y: y + big * 2.2), anchor: .topLeading)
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
