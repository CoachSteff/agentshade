import AppKit
import Carbon.HIToolbox

/// Testing aid behind `-snapshotSettings`: a picture of the real Settings window, sidebar included.
///
/// The picture comes from the window server, which composites the window exactly as it shows on screen: the glass
/// sidebar, its vibrant labels and the selected row included. `cacheDisplay` skips all three, which left the sidebar
/// blank. Capturing a window of this app's own needs no screen recording permission.
enum SettingsSnapshot {
    /// `-snapshotScale`: 1 (the default) or 2 for Retina pictures; anything else falls back to 1.
    static func scale(_ argument: Int) -> Int { argument == 2 ? 2 : 1 }

    /// The window server's picture of one of this app's windows, at the screen's pixel density or (`nominal`) one pixel per point.
    ///
    /// `CGWindowListCreateImage` is marked obsoleted in the macOS 15 SDK in favour of ScreenCaptureKit, which asks for
    /// screen recording permission even for your own windows. The function still ships and works, so it is looked up at run time.
    @MainActor static func windowImage(_ window: NSWindow, nominal: Bool) -> CGImage? {
        typealias Create = @convention(c) (CGRect, UInt32, CGWindowID, UInt32) -> Unmanaged<CGImage>?
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
        let create = unsafeBitCast(symbol, to: Create.self)
        let includingWindow: UInt32 = 1 << 3, ignoreFraming: UInt32 = 1 << 0, best: UInt32 = 1 << 3, nominalResolution: UInt32 = 1 << 4
        return create(.null, includingWindow, CGWindowID(window.windowNumber),
                      ignoreFraming | (nominal ? nominalResolution : best))?.takeRetainedValue()
    }

    /// Saves the picture as PNG; false when the window could not be captured.
    @MainActor static func save(_ window: NSWindow, scale: Int, to url: URL) -> Bool {
        guard var image = windowImage(window, nominal: scale == 1) else { return false }
        if image.width < Int(window.frame.width) * scale, let sharp = sharpened(image, window: window, scale: scale) { image = sharp }
        guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return false }
        return (try? png.write(to: url)) != nil
    }

    /// A Retina picture from a screen without one. The window server draws at the screen's density only, and its
    /// colours (the glass sidebar, the desktop's tint in the window background) are the real ones; `cacheDisplay` draws
    /// sharp at any density but without those. So the parts with text (the page beside the sidebar, the sidebar's rows,
    /// the window title) are drawn again at full density, and only their fine detail is laid on the window server's
    /// picture: each block of `scale`×`scale` pixels still averages to the window server's pixel.
    @MainActor static func sharpened(_ base: CGImage, window: NSWindow, scale: Int) -> CGImage? {
        let size = window.frame.size
        guard let frame = window.contentView?.superview, base.width == Int(size.width), base.height == Int(size.height) else { return nil }
        let width = base.width * scale, height = base.height * scale
        func context(_ w: Int, _ h: Int) -> CGContext? {
            CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        }
        // The window server's pixels, the same enlarged smoothly (kept outside the redrawn parts), and the sharp drawing.
        guard let real = context(base.width, base.height), let result = context(width, height), let sharp = context(width, height)
        else { return nil }
        real.draw(base, in: CGRect(x: 0, y: 0, width: base.width, height: base.height))
        result.interpolationQuality = .high
        result.draw(base, in: CGRect(x: 0, y: 0, width: width, height: height))
        sharp.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
        sharp.draw(base, in: CGRect(origin: .zero, size: size))

        func all<T: NSView>(_ type: T.Type, in v: NSView) -> [T] { ((v as? T).map { [$0] } ?? []) + v.subviews.flatMap { all(type, in: $0) } }
        var areas: [CGRect] = []
        /// Draws a view again at full density over `area` (window coordinates).
        func redraw(_ view: NSView, over area: CGRect, vibrant: Bool = false) {
            guard !area.isEmpty, let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * scale,
                                                           pixelsHigh: Int(view.bounds.height) * scale, bitsPerSample: 8, samplesPerPixel: 4,
                                                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
            else { return }
            rep.size = view.bounds.size
            view.cacheDisplay(in: view.bounds, to: rep)
            if vibrant { applyVibrancy(rep, of: view, scale: scale) }
            guard let picture = rep.cgImage else { return }
            sharp.saveGState()
            sharp.clip(to: area)
            sharp.draw(picture, in: view.convert(view.bounds, to: nil))
            sharp.restoreGState()
            areas.append(area.integral)
        }

        let content = window.contentLayoutRect   // below the title bar
        if let split = all(NSSplitView.self, in: frame).first, split.arrangedSubviews.count == 2 {
            let sidebar = split.arrangedSubviews[0], page = split.arrangedSubviews[1]
            redraw(page, over: page.convert(page.bounds, to: nil).intersection(content))
            if let list = all(NSTableView.self, in: sidebar).first {
                redraw(list, over: list.convert(list.bounds, to: nil).intersection(content), vibrant: true)
            }
        } else if let sheet = window.contentView {
            redraw(sheet, over: sheet.convert(sheet.bounds, to: nil))
        }
        for title in all(NSTextField.self, in: frame) where title.stringValue == window.title {
            redraw(title, over: title.convert(title.bounds, to: nil))
        }

        // result = real pixel + (sharp − the average of sharp over that pixel's block), per channel.
        guard let r = real.data?.assumingMemoryBound(to: UInt8.self), let out = result.data?.assumingMemoryBound(to: UInt8.self),
              let d = sharp.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        let blockArea = scale * scale
        for area in areas {
            // Window coordinates run up from the bottom; bitmap rows run down from the top.
            let xs = max(0, Int(area.minX))..<min(base.width, Int(area.maxX))
            let ys = max(0, base.height - Int(area.maxY))..<min(base.height, base.height - Int(area.minY))
            for y in ys { for x in xs {
                let realPixel = (y * base.width + x) * 4
                for c in 0..<4 {
                    var sum = 0
                    for dy in 0..<scale { for dx in 0..<scale { sum += Int(d[((y * scale + dy) * width + x * scale + dx) * 4 + c]) } }
                    let offset = Int(r[realPixel + c]) - (sum + blockArea / 2) / blockArea
                    for dy in 0..<scale { for dx in 0..<scale {
                        let i = ((y * scale + dy) * width + x * scale + dx) * 4 + c
                        out[i] = UInt8(min(255, max(0, Int(d[i]) + offset)))
                    } }
                }
            } }
        }
        return result.makeImage()
    }

    /// Vibrant text carries a colour matrix that the window server applies on screen and `cacheDisplay` skips, so light
    /// sidebar labels in dark came out black. Applies each matrix to the pixels it covers. (As Dayshade's sidebar snapshot.)
    @MainActor private static func applyVibrancy(_ rep: NSBitmapImageRep, of view: NSView, scale: Int) {
        func vibrant(_ v: NSView) -> [(CGRect, [Float])] {
            (v.layer?.sublayers ?? []).compactMap { layer -> (CGRect, [Float])? in
                guard let filter = layer.filters?.first as? NSObject,
                      filter.value(forKey: "name") as? String == "vibrantColorMatrix",
                      let value = filter.value(forKey: "inputColorMatrix") as? NSValue else { return nil }
                var m = [Float](repeating: 0, count: 20)
                m.withUnsafeMutableBytes { value.getValue($0.baseAddress!, size: $0.count) }
                return (v.convert(layer.frame, to: view).insetBy(dx: -2, dy: -2), m)
            } + v.subviews.flatMap(vibrant)
        }
        guard let data = rep.bitmapData else { return }
        for (rect, m) in vibrant(view) {
            let top = view.isFlipped ? rect.minY : view.bounds.height - rect.maxY
            let rows = max(0, Int(top) * scale)..<min(rep.pixelsHigh, Int((top + rect.height).rounded(.up)) * scale)
            let cols = max(0, Int(rect.minX) * scale)..<min(rep.pixelsWide, Int(rect.maxX.rounded(.up)) * scale)
            for y in rows { for x in cols {
                let p = data + y * rep.bytesPerRow + x * 4   // RGBA, premultiplied
                let a = Float(p[3]) / 255
                guard a > 0 else { continue }
                let c = (0..<3).map { Float(p[$0]) / 255 / a }
                for i in 0..<3 {
                    let v = m[i * 5] * c[0] + m[i * 5 + 1] * c[1] + m[i * 5 + 2] * c[2] + m[i * 5 + 3] * a + m[i * 5 + 4]
                    p[i] = UInt8((min(1, max(0, v)) * a * 255).rounded())
                }
            } }
        }
    }
}

/// A registrar that holds whatever it is given, except that one shortcut is refused exclusively, as if another app held it so.
final class SimulatedClash: HotKeyRegistrar {
    let refused: Shortcut
    init(refusing refused: Shortcut) { self.refused = refused }
    func register(_ shortcut: Shortcut, exclusive: Bool) -> OSStatus { exclusive && shortcut == refused ? OSStatus(eventHotKeyExistsErr) : noErr }
    func unregister() {}

    /// The warning Settings shows when ⌃⌥⌘K is taken while `current` is the shortcut, through the real controller.
    static func warning(keeping current: Shortcut) -> String? {
        let taken = Shortcut(keyCode: KeyboardLayout.keyCode(for: "k") ?? UInt32(kVK_ANSI_K), modifiers: UInt32(controlKey | optionKey | cmdKey))
        let controller = ShortcutController(registrar: SimulatedClash(refusing: taken))
        _ = controller.start(current)
        return controller.change(to: taken)
    }
}
