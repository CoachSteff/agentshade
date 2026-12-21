import Foundation

/// The overlay planner over plain display IDs; no windows, no screens, no UserDefaults.
func displayTests() {
    func plan(_ displays: [UInt32], main: UInt32? = nil, every: Bool, asleep: Bool = false, existing: [UInt32] = []) -> OverlayPlan {
        OverlayPlan.make(displays: displays, main: main, everyDisplay: every, asleep: asleep, existing: existing)
    }
    /// Applies a plan to the window list the way AppDelegate does.
    func apply(_ p: OverlayPlan, to existing: [UInt32]) -> [UInt32] {
        var rest = existing
        for r in p.retire { if let i = rest.firstIndex(of: r) { rest.remove(at: i) } }
        return rest + p.open
    }

    // No displays at all: nothing to open, nothing to crash, in both modes (even with no main display).
    for every in [true, false] {
        let p = plan([], main: nil, every: every)
        check(p.open.isEmpty && p.target.isEmpty && p.retire.isEmpty, "empty display list, every=\(every): no windows")
        let q = plan([], main: nil, every: every, existing: [1, 2])
        check(q.open.isEmpty && q.retire == [1, 2], "empty display list retires stale windows, every=\(every)")
    }

    // Single-display mode picks the main display, or the first one when main is unknown or not connected.
    check(plan([1, 2, 3], main: 2, every: false).open == [2], "single mode opens main")
    check(plan([1, 2, 3], main: nil, every: false).open == [1], "single mode without main opens first")
    check(plan([1, 2, 3], main: 9, every: false).open == [1], "single mode with unknown main opens first")
    check(plan([1, 2, 3], main: 2, every: true).open == [1, 2, 3], "every mode opens all")
    check(plan([1, 1, 2], every: true).open == [1, 2], "duplicate display IDs open one window")

    // List A to list B: exactly one window per intended display, the rest retired.
    var windows = apply(plan([1, 2], main: 1, every: true), to: [])
    check(windows == [1, 2], "A: two windows")
    windows = apply(plan([2, 3], main: 2, every: true, existing: windows), to: windows)
    check(windows.sorted() == [2, 3], "A to B: windows 2 and 3 only")
    check(plan([2, 3], main: 2, every: true, existing: [1, 2]).retire == [1], "A to B retires display 1")
    check(plan([2, 3], main: 2, every: true, existing: [1, 2]).open == [3], "A to B opens display 3")
    windows = apply(plan([5], main: 5, every: false, existing: windows), to: windows)
    check(windows == [5], "B to single display C: one window")
    let same = plan([2, 3], main: 2, every: true, existing: [2, 3])
    check(same.open.isEmpty && same.retire.isEmpty, "unchanged displays: nothing to do")
    check(plan([2], main: 2, every: false, existing: [2, 2]).retire == [2], "doubled window is retired")
    check(plan([1, 2], main: 2, every: false, existing: [1]).retire == [1] && plan([1, 2], main: 2, every: false, existing: [1]).open == [2],
          "main display changes in single mode: move the window")

    // Asleep blocks opening when work starts, and retires whatever is up.
    let asleepPlan = plan([1, 2], main: 1, every: true, asleep: true)
    check(asleepPlan.open.isEmpty && asleepPlan.target.isEmpty, "asleep: nothing opens")
    check(plan([1], main: 1, every: false, asleep: true, existing: [1]).retire == [1], "asleep retires windows")

    // After wake a manual open and dismiss work.
    var up = apply(plan([1, 2], main: 1, every: true, asleep: true), to: [])
    check(up.isEmpty, "asleep: still nothing up")
    up = apply(plan([1, 2], main: 1, every: true, asleep: false, existing: up), to: up)
    check(up == [1, 2], "after wake: manual open shows every display")
    up = apply(plan([1, 2], main: 1, every: true, asleep: false, existing: up), to: up)
    check(up == [1, 2], "repeated open does not double windows")
    up = apply(plan([], main: nil, every: true, existing: up), to: up)
    check(up.isEmpty, "dismiss (no target) retires everything")
}
