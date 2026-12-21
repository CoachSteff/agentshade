import Observation

/// Which Settings pane is showing. Shared by the Settings window and everything that opens it
/// (the menu's Settings and About items, the Dock, `-settingsPane`), so a caller can ask for a
/// pane whether the window is closed, open on another pane or hidden behind other windows.
@MainActor @Observable
final class SettingsNavigation {
    var pane: Pane

    /// Starts on the pane `name` names (a `-settingsPane` argument), or on Overlay.
    init(initial name: String? = nil) {
        pane = Pane.named(name) ?? .overlay
    }

    /// Switches to `pane`, or leaves the current pane alone when `pane` is nil.
    func show(_ pane: Pane?) {
        if let pane { self.pane = pane }
    }
}
