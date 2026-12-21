import Foundation

/// The Settings snapshot aid: which pane `-settingsPane` names, and which `-snapshotScale` is used.
func snapshotTests() {
    for pane in Pane.allCases {
        check(Pane.named(pane.rawValue) == pane, "-settingsPane \(pane.rawValue) names its pane")
        check(Pane.named(pane.title) == pane, "-settingsPane \"\(pane.title)\" names its pane by title")
    }
    check(Pane.named("LOOK") == .look, "pane names ignore case")
    check(Pane.named("quiet-times") == .quiet, "pane titles ignore spaces and dashes")
    check(Pane.named("colours") == nil && Pane.named(nil) == nil && Pane.named("") == nil, "unknown or missing panes name none")
    check(SettingsSnapshot.scale(2) == 2, "scale 2 gives Retina pictures")
    check(SettingsSnapshot.scale(0) == 1 && SettingsSnapshot.scale(1) == 1 && SettingsSnapshot.scale(3) == 1, "other scales fall back to 1")
}
