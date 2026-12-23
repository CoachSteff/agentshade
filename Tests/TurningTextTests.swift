import AppKit
import SwiftUI

/// The line around the dial is made once and then only turned, so no letter is drawn at a new angle per frame (B-062).
@MainActor func turningTextTests() {
    let font = NSFont.systemFont(ofSize: 10, weight: .semibold)
    let measure = { (ch: Character) in (size: CGSize(width: NSAttributedString(string: String(ch), attributes: [.font: font]).size().width, height: 12), baseline: 10.0) }

    // The whole scene, drawn at three rotations with one memory.
    var settings = ShadeSettings()
    settings.showLabels = true
    let memory = SceneMemory()
    func frame(_ sessions: [AgentSession], phase: Double) {
        memory.phase = phase
        let view = SceneView(input: SceneInput(sessions: sessions, settings: settings), fixedDate: Date(timeIntervalSinceReferenceDate: 819_564_600), memory: memory)
            .frame(width: 640, height: 400)
        _ = ImageRenderer(content: view).cgImage
    }
    let agents = AgentMonitor.demoSessions()
    for phase in [0.0, 1, 2] { frame(agents, phase: phase) }
    check(memory.dialText.builds == 1, "turning text: three rotations use one shape, made \(memory.dialText.builds)")
    frame([], phase: 3)
    check(memory.dialText.builds == 2, "turning text: another status makes a new shape, made \(memory.dialText.builds)")

    // Letters sit where they sat before: spread evenly round the middle, and cut off at the longest arc.
    let all = TurningText.angles(widths: [10, 20, 10], radius: 100, maxArc: 3)
    check(zip(all, [-0.15, 0, 0.15]).allSatisfy { abs($0 - $1) < 1e-9 } && all.count == 3, "turning text: letters centred on the line, got \(all)")
    check(TurningText.angles(widths: Array(repeating: 10, count: 10), radius: 100, maxArc: 0.5).count == 5, "turning text: letters past the longest arc are left out")

    let line = TurningText()
    func shape(_ text: String, _ font: NSFont) -> Path? {
        line.shape(.init(text: text, font: font, radius: 100, tracking: 2, maxArc: 6), measure: measure)
    }
    let box = shape("I", font)?.boundingRect ?? .zero
    check(abs(box.minX - 96) < 0.5 && box.width > 5 && box.height < 4 && abs(box.midY) < 1.5, "turning text: a letter at angle 0 stands on the circle, reading clockwise, got \(box)")
    check(TurningText.outline(" ", font: font)?.isEmpty == true, "turning text: a space is fine, and empty")
    for style in [TextStyle.braille, .runes, .ogham] {
        check(TurningText.outline(style.write("AGENTS"), font: font)?.isEmpty == false, "turning text: \(style.label) has outlines")
    }
    if let emoji = NSFont(name: "AppleColorEmoji", size: 10) {
        check(shape("😀", emoji) == nil && shape("7", emoji) == nil, "turning text: a colour font falls back to drawing letter by letter")
    }
}
