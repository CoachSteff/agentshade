import Foundation

private func target(_ id: String) -> ExploreTarget { .init(id: id, label: id, value: "") }

@MainActor func exploreFocusTests() {
    let ids = ["session:a", "session:b", "harness:codex", "model:claude", "core"]
    var f = ExploreFocus()
    f.setTargets(ids.map(target))

    // next and previous wrap; first call from nothing starts at either end
    f.next(); check(f.current == "session:a", "first next lands on the first target")
    f.previous(); check(f.current == "core", "previous from the first wraps to the last")
    f.next(); check(f.current == "session:a", "next from the last wraps to the first")
    f.last(); check(f.current == "core", "last")
    f.first(); check(f.current == "session:a", "first")
    var g = ExploreFocus(); g.setTargets(ids.map(target)); g.previous()
    check(g.current == "core", "previous from nothing starts at the end")
    var empty = ExploreFocus(); empty.next(); empty.previous(); empty.activate()
    check(empty.current == nil && empty.selected == nil, "no targets, nothing happens")

    // the path of the brief: session, harness, model, open, read, close, leave
    f.first(); f.next(); f.next()
    check(f.current == "harness:codex", "tabbed to a harness")
    f.activate(); check(f.selected == "harness:codex", "return opens its panel")
    f.next(); check(f.selected == "model:claude" && f.current == "model:claude", "an open panel follows the focus")
    check(f.back() == .closedPanel && f.selected == nil && f.current == "model:claude", "first Esc closes the panel and keeps focus")
    check(f.back() == .leave, "second Esc leaves Explore")
    f.activate(); check(f.selected == "model:claude", "activate again")

    // mouse
    f.click("core"); check(f.selected == "core" && f.current == "core", "click selects and focuses")
    f.click("core"); check(f.selected == nil, "clicking the same target closes the panel")
    f.click(nil); check(f.selected == nil && f.current == "core", "clicking empty space closes it, focus stays")

    // targets change under you
    f.setTargets(["session:a"].map(target)); check(f.current == nil, "focus is dropped when its target is gone")

    // keys
    check(ExploreKey.from(keyCode: 48, shift: false) == .next, "tab")
    check(ExploreKey.from(keyCode: 48, shift: true) == .previous, "shift-tab")
    check(ExploreKey.from(keyCode: 124, shift: false) == .next && ExploreKey.from(keyCode: 125, shift: false) == .next, "right, down")
    check(ExploreKey.from(keyCode: 123, shift: false) == .previous && ExploreKey.from(keyCode: 126, shift: false) == .previous, "left, up")
    check(ExploreKey.from(keyCode: 36, shift: false) == .activate && ExploreKey.from(keyCode: 49, shift: false) == .activate, "return, space")
    check(ExploreKey.from(keyCode: 0, shift: false) == nil && ExploreKey.from(keyCode: 53, shift: false) == nil, "letters and Esc are not Explore keys")

    // the target list with demo agents covers a session, a harness and a model
    let list = ExploreTargets.make(sessions: AgentMonitor.demoSessions(), disabledHarnesses: [], groups: [])
    check(list.contains { $0.id.hasPrefix("session:") } && list.contains { $0.id.hasPrefix("harness:") } && list.contains { $0.id.hasPrefix("model:") }, "demo agents give sessions, harnesses and models")
    check(list.first?.id.hasPrefix("session:") == true && list.last?.id == "core", "sessions first, core last without a vault")
    check(list.allSatisfy { !$0.label.isEmpty }, "every target has a name")
}
