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
}
