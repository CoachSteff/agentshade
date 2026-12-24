import AppKit
import SwiftUI

/// Words written along a circle that turns with every frame, such as the line around the dial.
///
/// macOS keeps a bitmap of every letter at every angle it was drawn at. A line that turns a little each frame
/// adds a hundred new ones thirty times a second, which costs memory and makes each next lookup slower (B-062).
/// So a turning line is made of letter outlines once, and only the finished shape turns.
final class TurningText {
    /// Everything the shape depends on. The angle and the colour are left out on purpose: they change per frame.
    struct Key: Equatable {
        var text: String
        var font: NSFont
        var radius: Double
        var tracking: Double
        var maxArc: Double
    }

    /// One letter as measured by the text system: its size and how far its baseline is from its top.
    struct Letter {
        var outline: Path
        var width: Double
        var height: Double
        var baseline: Double
    }

    private var key: Key?
    private var path: Path?
    /// How often a shape was made: once per text, however many frames draw it.
    private(set) var builds = 0

    /// The line around (0, 0) with its middle at angle 0, or nil when the font has letters without an outline.
    func shape(_ key: Key, measure: (Character) -> (size: CGSize, baseline: Double)) -> Path? {
        if key == self.key { return path }
        self.key = key
        builds += 1
        var known: [Character: Letter] = [:]
        var letters: [Letter] = []
        for ch in key.text {
            if known[ch] == nil {
                guard let outline = Self.outline(String(ch), font: key.font) else { path = nil; return nil }
                let m = measure(ch)
                known[ch] = Letter(outline: outline, width: m.size.width, height: m.size.height, baseline: m.baseline)
            }
            letters.append(known[ch]!)
        }
        path = Self.line(letters, radius: key.radius, tracking: key.tracking, maxArc: key.maxArc)
        return path
    }

    /// Where each letter's middle goes, as an angle from the middle of the line. Letters that do not fit in `maxArc` are left out.
    static func angles(widths: [Double], radius: Double, maxArc: Double) -> [Double] {
        let arc = min(maxArc, widths.reduce(0, +) / radius)
        var a = -arc / 2
        var out: [Double] = []
        for w in widths {
            let step = w / radius
            if a + step > arc / 2 + 0.001 { break }
            out.append(a + step / 2)
            a += step
        }
        return out
    }

    static func line(_ letters: [Letter], radius: Double, tracking: Double, maxArc: Double) -> Path {
        var out = Path()
        for (mid, l) in zip(angles(widths: letters.map { $0.width + tracking }, radius: radius, maxArc: maxArc), letters) {
            out.addPath(l.outline, transform: CGAffineTransform(translationX: cos(mid) * radius, y: sin(mid) * radius)
                .rotated(by: mid + .pi / 2)
                .translatedBy(x: -l.width / 2, y: l.baseline - l.height / 2))
        }
        return out
    }

    /// The shape of `text` with its baseline at y = 0, y pointing down. Letters the font lacks come from the font macOS
    /// falls back to. Nil when a visible letter has no outline, as in a colour or bitmap font.
    static func outline(_ text: String, font: NSFont) -> Path? {
        if CTFontGetSymbolicTraits(font).contains(.traitColorGlyphs) { return nil }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        var out = Path()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let n = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: n), at = [CGPoint](repeating: .zero, count: n)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetPositions(run, CFRange(), &at)
            let attributes = CTRunGetAttributes(run) as NSDictionary
            let face = attributes[kCTFontAttributeName as String] as! CTFont
            for (glyph, p) in zip(glyphs, at) {
                if let shape = CTFontCreatePathForGlyph(face, glyph, nil) {
                    out.addPath(Path(shape), transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: p.x, ty: -p.y))
                } else {
                    var g = glyph
                    if !CTFontGetBoundingRectsForGlyphs(face, .default, &g, nil, 1).isEmpty { return nil }
                }
            }
        }
        // The text system thickens small light letters by about this much; without it the line would look dimmer than before.
        let thicker = out.cgPath.copy(strokingWithWidth: font.pointSize * 0.029, lineCap: .round, lineJoin: .round, miterLimit: 1)
        return Path(out.cgPath.union(thicker, using: .winding))
    }
}
