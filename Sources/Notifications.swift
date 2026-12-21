import Foundation

/// One alert to post.
struct Notice: Equatable {
    var title: String
    var body: String
}

/// Decides what to announce when agents stop. Pure over its inputs: no clock, no UserDefaults,
/// no notification centre. In "when all are done" mode it keeps the eligible runs of the current
/// busy period and hands them out once, when the last real agent has stopped.
struct NotificationBatcher {
    private(set) var pending: [AgentSession] = []

    /// - Parameters:
    ///   - done: sessions that just stopped.
    ///   - stillWorking: whether any real agent still works after this stop.
    ///   - mayAnnounce: the away-only condition, evaluated now (at delivery).
    mutating func finished(_ done: [AgentSession], stillWorking: Bool, mayAnnounce: Bool,
                           notify: NotifyMode, minWork: Double) -> [Notice] {
        guard notify != .off else { pending = []; return [] }
        let real = done.filter { ($0.workedFor ?? 0) >= max(15, minWork) }
        if notify == .each {
            pending = []
            guard !real.isEmpty, mayAnnounce else { return [] }
            return real.map { Notice(title: $0.ended ? "\($0.title) is done" : "\($0.title) went quiet", body: Self.line($0)) }
        }
        pending += real
        guard !stillWorking else { return [] }
        let list = pending
        pending = []   // the next busy period starts empty
        guard !list.isEmpty, mayAnnounce else { return [] }
        if list.count == 1 {
            let d = list[0]
            return [Notice(title: d.ended ? "\(d.title) is done" : "\(d.title) went quiet", body: Self.line(d))]
        }
        let ended = list.filter(\.ended).count
        let quiet = list.count - ended
        let title = quiet == 0 ? "All \(list.count) agents are done"
            : ended == 0 ? "\(quiet) agents went quiet"
            : "\(ended) done, \(quiet) went quiet"
        return [Notice(title: title, body: list.prefix(4).map(Self.line).joined(separator: "\n"))]
    }

    static func line(_ d: AgentSession) -> String {
        let mins = Int(((d.workedFor ?? 0) / 60).rounded())
        let how = d.ended ? "finished" : "may be waiting for you"
        return "\(d.harness.name) · \(d.model.name) · \(how) after \(mins < 1 ? "under a minute" : "\(mins) min")"
    }
}
