import Foundation

/// What the overlay should do about its windows, decided from plain values so it can be tested without a screen.
struct OverlayPlan: Equatable {
    /// Displays that need a new window.
    var open: [UInt32]
    /// Existing windows (by display ID, one entry per window) that must go: the display is gone, not wanted, or doubled.
    var retire: [UInt32]
    /// Displays that should have a window afterwards.
    var target: [UInt32]

    /// - displays: IDs of the connected displays. main: the main display, if the system names one.
    /// - existing: display ID of each window currently up (may contain duplicates or IDs that no longer exist).
    static func make(displays: [UInt32], main: UInt32?, everyDisplay: Bool, asleep: Bool, existing: [UInt32]) -> OverlayPlan {
        var target: [UInt32] = []
        if !asleep && !displays.isEmpty {
            if everyDisplay {
                for d in displays where !target.contains(d) { target.append(d) }
            } else if let main, displays.contains(main) {
                target = [main]
            } else {
                target = [displays[0]]
            }
        }
        var kept = Set<UInt32>()
        var retire: [UInt32] = []
        for id in existing {
            if target.contains(id) && !kept.contains(id) { kept.insert(id) } else { retire.append(id) }
        }
        return OverlayPlan(open: target.filter { !kept.contains($0) }, retire: retire, target: target)
    }
}
