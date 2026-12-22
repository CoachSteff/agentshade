import Observation

/// Which Settings pane is showing. Shared by the Settings window and everything that opens it
/// (the menu's Settings and About items, the Dock, `-settingsPane`), so a caller can ask for a
/// pane whether the window is closed, open on another pane or hidden behind other windows.
@MainActor @Observable
final class SettingsNavigation {
    var pane: Pane
    /// Whether the live preview animates. The app turns it off while nobody can see it, so the shade gets every frame.
    var previewRuns = true

    /// Starts on the pane `name` names (a `-settingsPane` argument), or on Overlay.
    init(initial name: String? = nil) {
        pane = Pane.named(name) ?? .overlay
    }

    /// Switches to `pane`, or leaves the current pane alone when `pane` is nil.
    func show(_ pane: Pane?) {
        if let pane { self.pane = pane }
    }
}

/// When the Settings preview is worth drawing, decided from plain values so it can be tested without a window.
enum SettingsPreview {
    /// - onScreen: the window is open, not miniaturised, and macOS reports part of it as visible.
    /// - windowDisplay: the display the window is on. shaded: the displays the shade covers now; macOS does not count
    ///   a see-through shade (frosted, or fading) as covering what is behind it.
    static func runs(onScreen: Bool, windowDisplay: UInt32?, shaded: [UInt32]) -> Bool {
        onScreen && !(windowDisplay.map(shaded.contains) ?? !shaded.isEmpty)
    }
}
