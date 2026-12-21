import Foundation
import Observation

/// One thing Explore lets you pick, in words VoiceOver can read.
struct ExploreTarget: Equatable, Identifiable {
    var id: String        // "session:…", "harness:…", "model:…", "core" or "group:3"
    var label: String
    var value: String
}

enum ExploreTargets {
    /// Every target in focus order: sessions, harnesses, models, the core, then constellations.
    /// Mirrors what the scene draws (at most 18 sessions, the harnesses and models it keeps on screen).
    static func make(sessions: [AgentSession], disabledHarnesses: [Harness], groups: [Sky.Group]) -> [ExploreTarget] {
        let disabled = Set(disabledHarnesses)
        var harnesses = [Harness.claudeCode, .codex, .craftAgents, .antigravity].filter { !disabled.contains($0) }
        for h in Harness.allCases where !harnesses.contains(h) && sessions.contains(where: { $0.harness == h }) { harnesses.append(h) }
        var models = ModelFamily.core
        if sessions.contains(where: { $0.model == .other }) { models.append(.other) }

        let rank = { (h: Harness) in harnesses.firstIndex(of: h) ?? 99 }
        let shown = Array(sessions.sorted { (rank($0.harness), $0.title) < (rank($1.harness), $1.title) }.prefix(18))
        var out: [ExploreTarget] = []
        for s in shown {
            let status = s.working ? (s.activity ?? "working") : (s.ended ? "done" : "quiet, may be waiting for you")
            out.append(.init(id: "session:\(s.id)", label: "Session \(s.title)", value: "\(status), \(s.harness.name), \(s.modelName.isEmpty ? s.model.name : s.modelName)"))
        }
        for h in harnesses {
            let mine = sessions.filter { $0.harness == h }
            out.append(.init(id: "harness:\(h.rawValue)", label: "Harness \(h.name)", value: count(mine)))
        }
        for m in models {
            out.append(.init(id: "model:\(m.rawValue)", label: "Model \(m.name)", value: count(sessions.filter { $0.model == m })))
        }
        let working = sessions.filter(\.working).count
        out.append(.init(id: "core", label: "The core, shared intelligence", value: "\(working) working, \(sessions.count) sessions in the last 10 minutes"))
        for (i, g) in groups.enumerated() {
            out.append(.init(id: "group:\(i)", label: "\(g.band ? "Milky Way" : "Constellation") \(g.name)", value: "\(g.count) notes"))
        }
        return out
    }

    private static func count(_ mine: [AgentSession]) -> String {
        let w = mine.filter(\.working).count
        return "\(w) of \(mine.count) \(mine.count == 1 ? "session" : "sessions") working"
    }
}

/// What a key press means in Explore.
enum ExploreKey: Equatable {
    case next, previous, first, last, activate

    static func from(keyCode: UInt16, shift: Bool) -> ExploreKey? {
        switch keyCode {
        case 48: shift ? .previous : .next            // Tab
        case 124, 125: .next                           // → ↓
        case 123, 126: .previous                       // ← ↑
        case 115: .first                               // Home
        case 119: .last                                // End
        case 36, 76, 49: .activate                     // Return, Enter, Space
        default: nil
        }
    }
}

/// The keyboard focus order of Explore as plain data: which target has focus and which one has its panel open.
struct ExploreFocus: Equatable {
    var targets: [ExploreTarget] = []
    var current: String?
    /// The target whose details panel is open.
    var selected: String?

    enum Back: Equatable { case closedPanel, leave }

    private var index: Int? { current.flatMap { id in targets.firstIndex { $0.id == id } } }

    mutating func setTargets(_ new: [ExploreTarget]) {
        targets = new
        if let current, !new.contains(where: { $0.id == current }) { self.current = nil }
    }

    private mutating func move(to i: Int) {
        guard targets.indices.contains(i) else { return }
        current = targets[i].id
        if selected != nil { selected = current }   // an open panel follows the focus
    }

    mutating func next() {
        guard !targets.isEmpty else { return }
        move(to: index.map { ($0 + 1) % targets.count } ?? 0)
    }

    mutating func previous() {
        guard !targets.isEmpty else { return }
        move(to: index.map { ($0 + targets.count - 1) % targets.count } ?? targets.count - 1)
    }

    mutating func first() { move(to: 0) }
    mutating func last() { move(to: targets.count - 1) }

    /// Opens the panel of the focused target (and does nothing when nothing has focus).
    mutating func activate() {
        guard let current else { return }
        selected = current
    }

    /// A click or VoiceOver press on a target: focus it and toggle its panel.
    mutating func click(_ id: String?) {
        current = id ?? current
        selected = (id == selected) ? nil : id
    }

    /// Esc: the panel closes first; with no panel open, Explore itself.
    mutating func back() -> Back {
        if selected != nil { selected = nil; return .closedPanel }
        return .leave
    }

    mutating func apply(_ key: ExploreKey) {
        switch key {
        case .next: next()
        case .previous: previous()
        case .first: first()
        case .last: last()
        case .activate: activate()
        }
    }
}

/// Shared by the overlay's view and the app's key monitor.
@MainActor @Observable
final class ExploreModel {
    var focus = ExploreFocus()
    /// The focus ring only shows once a key has been used, so mouse use looks as before.
    var keyboard = false

    /// True when the key was Explore's.
    func handle(keyCode: UInt16, shift: Bool) -> Bool {
        guard let key = ExploreKey.from(keyCode: keyCode, shift: shift) else { return false }
        keyboard = true
        focus.apply(key)
        return true
    }
}
