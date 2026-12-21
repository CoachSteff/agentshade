import Foundation

/// Grouped and per-session notification decisions; settings and away state are passed in as values.
func notificationTests() {
    func run(_ title: String, worked: TimeInterval, ended: Bool = true) -> AgentSession {
        var s = AgentSession(id: title, harness: .claudeCode, model: .claude, modelName: "claude", title: title,
                             activity: nil, lastWrite: Date(), working: false)
        s.ended = ended
        s.workedFor = worked
        return s
    }
    let a = run("A", worked: 300), bShort = run("B", worked: 5)

    // A finishes while B still works; B then stops too soon to announce.
    var b = NotificationBatcher()
    let first = b.finished([a], stillWorking: true, mayAnnounce: true, notify: .all, minWork: 0)
    check(first.isEmpty, "no alert while another agent still works")
    let last = b.finished([bShort], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0)
    check(last.count == 1, "exactly one grouped alert once all stop")
    check(last.first?.title == "A is done" && last.first?.body.contains("finished after 5 min") == true, "alert names A")
    check(b.pending.isEmpty, "next busy period starts with an empty batch")
    check(b.finished([bShort], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0).isEmpty, "nothing carried over")

    // Several eligible runs are grouped into one alert.
    var g = NotificationBatcher()
    _ = g.finished([a], stillWorking: true, mayAnnounce: true, notify: .all, minWork: 0)
    let many = g.finished([run("C", worked: 100)], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0)
    check(many.count == 1 && many[0].title == "All 2 agents are done", "two runs make one grouped alert")

    // A quiet timeout is not worded as a completed turn.
    var q = NotificationBatcher()
    let quiet = q.finished([run("Q", worked: 120, ended: false)], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0)
    check(quiet.first?.title == "Q went quiet" && quiet.first?.body.contains("may be waiting for you") == true, "quiet is not 'done'")

    // Grouped: a mix of ended and quiet runs does not claim all are done.
    var mx = NotificationBatcher()
    _ = mx.finished([a], stillWorking: true, mayAnnounce: true, notify: .all, minWork: 0)
    let mixed = mx.finished([run("Q", worked: 120, ended: false)], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0)
    check(mixed.count == 1 && mixed[0].title == "1 done, 1 went quiet" && !mixed[0].title.contains("All")
          && mixed[0].body.contains("may be waiting for you"), "mixed grouped alert is not 'all done'")

    // Grouped: all quiet runs are worded as quiet, never done.
    var aq = NotificationBatcher()
    _ = aq.finished([run("Q1", worked: 120, ended: false)], stillWorking: true, mayAnnounce: true, notify: .all, minWork: 0)
    let allQuiet = aq.finished([run("Q2", worked: 90, ended: false)], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0)
    check(allQuiet.count == 1 && allQuiet[0].title == "2 agents went quiet" && !allQuiet[0].title.contains("done")
          && !allQuiet[0].body.contains("finished"), "all-quiet grouped alert is not 'done'")

    // Off, or away condition failing at delivery: no alert, and nothing leaks into the next period.
    var o = NotificationBatcher()
    check(o.finished([a], stillWorking: false, mayAnnounce: true, notify: .off, minWork: 0).isEmpty, "off gives no alert")
    var m = NotificationBatcher()
    _ = m.finished([a], stillWorking: true, mayAnnounce: true, notify: .all, minWork: 0)
    check(m.finished([bShort], stillWorking: false, mayAnnounce: true, notify: .off, minWork: 0).isEmpty, "toggled off mid-period gives no alert")
    check(m.pending.isEmpty, "toggling off clears the batch")
    var w = NotificationBatcher()
    _ = w.finished([a], stillWorking: true, mayAnnounce: true, notify: .all, minWork: 0)
    check(w.finished([bShort], stillWorking: false, mayAnnounce: false, notify: .all, minWork: 0).isEmpty, "away failing at delivery gives no alert")
    check(w.pending.isEmpty, "dropped batch does not carry over")

    // All runs too short: nothing. minWork raises the bar.
    var s = NotificationBatcher()
    check(s.finished([bShort], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 0).isEmpty, "too short gives no alert")
    check(s.finished([a], stillWorking: false, mayAnnounce: true, notify: .all, minWork: 600).isEmpty, "below minWork gives no alert")

    // Per-session mode is unchanged.
    var e = NotificationBatcher()
    let each = e.finished([a, run("Q", worked: 60, ended: false), bShort], stillWorking: true, mayAnnounce: true, notify: .each, minWork: 0)
    check(each.map(\.title) == ["A is done", "Q went quiet"], "each mode posts per eligible session immediately")
    check(e.finished([a], stillWorking: true, mayAnnounce: false, notify: .each, minWork: 0).isEmpty, "each mode honours away")
}
