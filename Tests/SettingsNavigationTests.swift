import Foundation

@MainActor func settingsNavigationTests() {
    // `check` takes a nonisolated autoclosure, so read the main-actor pane into a local first.
    func start(_ name: String?) -> Pane { SettingsNavigation(initial: name).pane }
    let byDefault = start(nil), about = start("about"), quiet = start("Quiet Times"), unknown = start("nonsense")
    check(byDefault == .overlay, "Settings starts on Overlay by default")
    check(about == .about, "-settingsPane about starts on About")
    check(quiet == .quiet, "a pane title selects that pane")
    check(unknown == .overlay, "an unknown pane falls back to Overlay")

    let nav = SettingsNavigation(initial: "look")
    nav.show(.about)
    var pane = nav.pane
    check(pane == .about, "asking for About while on Look switches to About")
    nav.show(nil)
    pane = nav.pane
    check(pane == .about, "opening Settings without a pane keeps the current one")
    nav.show(.look)
    pane = nav.pane
    check(pane == .look, "asking for another pane switches back")

    // The live preview draws only while it can be seen (B-049).
    check(SettingsPreview.runs(onScreen: true, windowDisplay: 1, shaded: []), "preview runs while Settings is visible")
    check(!SettingsPreview.runs(onScreen: false, windowDisplay: 1, shaded: []), "preview stops while Settings is closed, miniaturised or covered")
    check(!SettingsPreview.runs(onScreen: true, windowDisplay: 1, shaded: [1, 2]), "preview stops behind the shade, also a see-through one")
    check(SettingsPreview.runs(onScreen: true, windowDisplay: 2, shaded: [1]), "preview runs on a display the shade leaves free")
    check(!SettingsPreview.runs(onScreen: true, windowDisplay: nil, shaded: [1]), "preview stops under the shade when its display is unknown")
}
