import AppKit
import SwiftUI

/// The first click on the shade counts, on every display and backdrop, and its window can take the keys (B-048).
@MainActor func overlayWindowTests() {
    let host = OverlayHostingView(rootView: Color.black.contentShape(Rectangle()).onTapGesture {})
    host.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
    check(host.acceptsFirstMouse(for: nil), "the overlay takes the click that brings it forward")

    // Frosted glass puts the scene inside a blur view: the click must still land on a view that takes it.
    let blur = NSVisualEffectView(frame: host.frame)
    blur.addSubview(host)
    let win = OverlayWindow(frame: host.frame, defer: true)
    win.isReleasedWhenClosed = false
    win.contentView = blur
    let hit = blur.hitTest(CGPoint(x: 100, y: 50))
    check(hit?.acceptsFirstMouse(for: nil) == true, "the view under the pointer takes the first click, got \(String(describing: hit))")
    check(win.canBecomeKey && win.canBecomeMain, "the borderless overlay window can take the keys")
    check(win.styleMask.contains(.nonactivatingPanel) && !win.hidesOnDeactivate && !win.becomesKeyOnlyIfNeeded,
          "the overlay takes the keys, and stays, while another app is in front")
}
