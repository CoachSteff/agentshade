// Sets the guest display to 1440x810 points at Retina (2880x1620 pixels): large text, and few enough pixels for a smooth recording.
import CoreGraphics
let d = CGMainDisplayID()
let ms = CGDisplayCopyAllDisplayModes(d, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as! [CGDisplayMode]
for m in ms { print(m.width, m.height, m.pixelWidth, m.pixelHeight, m.refreshRate) }
if let m = ms.first(where: { $0.width == 1440 && $0.height == 810 && $0.pixelWidth == 2880 }) {
    var c: CGDisplayConfigRef?; CGBeginDisplayConfiguration(&c); CGConfigureDisplayWithDisplayMode(c, d, m, nil)
    print("set", CGCompleteDisplayConfiguration(c, .permanently).rawValue)
}
