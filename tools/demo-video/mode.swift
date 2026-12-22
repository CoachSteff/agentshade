// mode [1|2]: sets the guest display to 1440x810 points, at Retina (2, the default: 2880x1620 pixels) or not (1, for scene c).
// Restart the VM afterwards: its VNC server does not survive a change of mode.
import CoreGraphics
let scale = CommandLine.arguments.dropFirst().first.flatMap(Int.init) ?? 2
let d = CGMainDisplayID()
let ms = CGDisplayCopyAllDisplayModes(d, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as! [CGDisplayMode]
for m in ms { print(m.width, m.height, m.pixelWidth, m.pixelHeight, m.refreshRate) }
if let m = ms.first(where: { $0.width == 1440 && $0.height == 810 && $0.pixelWidth == 1440 * scale }) {
    var c: CGDisplayConfigRef?; CGBeginDisplayConfiguration(&c); CGConfigureDisplayWithDisplayMode(c, d, m, nil)
    print("set", CGCompleteDisplayConfiguration(c, .permanently).rawValue)
}
