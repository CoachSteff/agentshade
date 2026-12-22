import Foundation

@MainActor private final class FakeUpdateBackend: UpdateBackend {
    var requests: [String] = []                       // the User-Agent of each request
    var pending: [@MainActor (UpdateResponse?) -> Void] = []
    func fetchLatest(userAgent: String, completion: @escaping @MainActor (UpdateResponse?) -> Void) {
        requests.append(userAgent)
        pending.append(completion)
    }
    func answer(_ response: UpdateResponse?) { pending.removeFirst()(response) }
}

private func json(_ tag: String, _ url: String = "https://github.com/CoachSteff/agentshade/releases/tag/v9") -> Data {
    Data(#"{"tag_name": "\#(tag)", "html_url": "\#(url)", "name": "x"}"#.utf8)
}

@MainActor private func make(current: String = "1.6.0") -> (UpdateChecker, FakeUpdateBackend, UserDefaults) {
    let suite = "agentshade.tests.updates"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    let backend = FakeUpdateBackend()
    return (UpdateChecker(currentVersion: current, userAgentVersion: "1.6.0", backend: backend, defaults: defaults), backend, defaults)
}

@MainActor func updateCheckTests() {
    // Parsing.
    check(AppVersion("v1.6.0") == AppVersion("1.6.0"), "leading v is ignored")
    check(AppVersion("V1.6.0") == AppVersion("1.6.0"), "leading capital V is ignored")
    check(AppVersion("1.6") == AppVersion("1.6.0"), "two-part version equals .0")
    check(AppVersion("1.6.0")?.display == "1.6.0", "display drops nothing")
    check(AppVersion("v1.6")?.display == "1.6", "display drops the v")
    check(AppVersion("1.6.0-beta.1")?.prerelease == "beta.1", "prerelease suffix is read")
    for bad in ["", "v", "latest", "1..2", "1.x", "1.6.0.", "-1.0", "1.6.0-", " 1.6.0", "1.2.3.4.5"] {
        check(AppVersion(bad) == nil, "malformed version is rejected: '\(bad)'")
    }

    // Comparison.
    let v = { (s: String) in AppVersion(s)! }
    check(v("1.6.0") > v("1.5.0"), "minor bump is newer")
    check(v("1.10.0") > v("1.9.9"), "numbers compare as numbers, not text")
    check(v("2.0") > v("1.99.99"), "major bump is newer")
    check(v("1.6.1") > v("1.6"), "patch beats a two-part version")
    check(v("1.6.0-beta.1") < v("1.6.0"), "a prerelease is lower than its release")
    check(v("1.6.0-beta.2") > v("1.6.0-beta.1"), "prereleases compare among themselves")
    check(v("1.6.0-beta.1") > v("1.5.9"), "a prerelease is still newer than the release before")
    check(!(v("v1.6.0") > v("1.6.0")) && !(v("v1.6.0") < v("1.6.0")), "equal versions are neither newer nor older")

    // Decision: notice only when the latest release is strictly newer.
    check(UpdateCheck.newer(tag: "v1.6.0", than: "1.5.0") == AppVersion("1.6.0"), "newer tag gives a notice")
    check(UpdateCheck.newer(tag: "v1.6.0", than: "1.6.0") == nil, "equal gives none")
    check(UpdateCheck.newer(tag: "v1.5.0", than: "1.6.0") == nil, "older gives none")
    check(UpdateCheck.newer(tag: "1.6.0-beta.1", than: "1.6.0") == nil, "prerelease of the running version gives none")
    check(UpdateCheck.newer(tag: "nightly", than: "1.5.0") == nil, "malformed tag gives none")
    check(UpdateCheck.newer(tag: "v1.6.0", than: "?") == nil, "unknown running version gives none")

    // Response parsing.
    let ok = UpdateCheck.release(from: UpdateResponse(status: 200, body: json("v1.6.0", "https://github.com/CoachSteff/agentshade/releases/tag/v1.6.0")))
    check(ok?.version == AppVersion("1.6.0") && ok?.url.absoluteString == "https://github.com/CoachSteff/agentshade/releases/tag/v1.6.0",
          "200 with tag and html_url parses")
    check(UpdateCheck.release(from: UpdateResponse(status: 404, body: json("v1.6.0"))) == nil, "non-200 is ignored")
    check(UpdateCheck.release(from: UpdateResponse(status: 200, body: Data("not json".utf8))) == nil, "bad JSON is ignored")
    check(UpdateCheck.release(from: UpdateResponse(status: 200, body: Data(#"{"tag_name": "v1.6.0"}"#.utf8))) == nil, "missing html_url is ignored")
    check(UpdateCheck.release(from: UpdateResponse(status: 200, body: json("v1.6.0", "http://evil.example/x"))) == nil,
          "a release page outside github.com is ignored")
    check(UpdateCheck.release(from: UpdateResponse(status: 200, body: json("v1.6.0", "https://github.com/someone/else/releases/tag/v1.6.0"))) == nil,
          "a release page of another repository is ignored")
    check(UpdateCheck.release(from: UpdateResponse(status: 200, body: Data("[]".utf8))) == nil, "a JSON array is ignored")

    // Once a day.
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    check(UpdateCheck.isDue(lastCheck: nil, now: now), "never checked: due")
    check(!UpdateCheck.isDue(lastCheck: now.addingTimeInterval(-3600), now: now), "checked an hour ago: not due")
    check(!UpdateCheck.isDue(lastCheck: now.addingTimeInterval(-86_399), now: now), "just under a day: not due")
    check(UpdateCheck.isDue(lastCheck: now.addingTimeInterval(-86_400), now: now), "a day ago: due")
    check(UpdateCheck.isDue(lastCheck: now.addingTimeInterval(86_400 * 3), now: now), "last check in the future (clock moved back): due")

    // The request.
    check(GitHubUpdateBackend.request(userAgent: "Agentshade/1.6.0").url?.absoluteString
          == "https://api.github.com/repos/CoachSteff/agentshade/releases/latest", "the one URL")
    let req = GitHubUpdateBackend.request(userAgent: "Agentshade/1.6.0")
    check(req.httpMethod == "GET" && req.httpBody == nil, "a GET with no body")
    check(req.value(forHTTPHeaderField: "User-Agent") == "Agentshade/1.6.0", "User-Agent names the app and version")
    check(req.timeoutInterval > 0 && req.timeoutInterval <= 30, "has a short timeout")
    check(req.httpShouldHandleCookies == false, "sends no cookies")

    // The checker: automatic check once a day, stored in user defaults.
    do {
        let (c, b, d) = make(current: "1.5.0")
        c.checkIfDue(automatic: true, now: now)
        check(b.requests == ["Agentshade/1.6.0"], "first automatic check sends one request")
        check(d.object(forKey: UpdateChecker.lastCheckKey) as? Date == now, "last-check time is stored")
        c.checkIfDue(automatic: true, now: now.addingTimeInterval(60))
        check(b.requests.count == 1, "a second check the same day sends nothing")
        b.answer(UpdateResponse(status: 200, body: json("v1.6.0")))
        check(c.available?.version == AppVersion("1.6.0"), "newer release becomes available")
        check(c.menuTitle == "Update to 1.6.0 available…", "menu wording")
        c.checkIfDue(automatic: true, now: now.addingTimeInterval(86_400))
        b.answer(nil)
        check(c.available?.version == AppVersion("1.6.0"), "a later failure leaves the notice as it was")
    }
    do {
        let (c, b, d) = make(current: "1.6.0")
        c.checkIfDue(automatic: false, now: now)
        check(b.requests.isEmpty && d.object(forKey: UpdateChecker.lastCheckKey) == nil, "automatic off: nothing is sent")
        c.checkNow(now: now)
        check(b.requests.count == 1, "the menu item still checks when automatic is off")
        b.answer(UpdateResponse(status: 200, body: json("v1.6.0")))
        check(c.available == nil, "equal version: no notice")
    }
    do {
        let (c, b, _) = make(current: "1.5.0")
        for response in [nil, UpdateResponse(status: 500, body: json("v9.0.0")), UpdateResponse(status: 200, body: Data("{".utf8))] {
            c.checkNow(now: now)
            b.answer(response)
            check(c.available == nil, "offline, non-200 and bad JSON show nothing")
        }
    }
    do {
        let (c, b, _) = make(current: "1.5.0")
        var results: [UpdateChecker.Outcome] = []
        c.checkNow(now: now) { results.append($0) }
        b.answer(UpdateResponse(status: 200, body: json("v1.6.0")))
        c.checkNow(now: now) { results.append($0) }
        b.answer(nil)
        check(results.count == 2, "a manual check reports back")
        if results.count == 2 {
            if case .available = results[0] {} else { check(false, "manual: newer reported as available") }
            if case .failed = results[1] {} else { check(false, "manual: failure reported as failed") }
        }
        let (c2, b2, _) = make(current: "1.6.0")
        var latest = false
        c2.checkNow(now: now) { if case .upToDate = $0 { latest = true } }
        b2.answer(UpdateResponse(status: 200, body: json("v1.6.0")))
        check(latest, "manual: equal reported as up to date")
    }

    // Check Now in Settings › General: the menu's check, whatever the toggle says, and the stored toggle stays as it was.
    for automatic in [false, true] {
        let (c, b, d) = make(current: "1.5.0")
        var settings = ShadeSettings(); settings.checkForUpdates = automatic
        let stored = try! JSONEncoder().encode(settings)
        d.set(stored, forKey: "settings.v1")
        check(!c.isChecking, "no check runs yet: the button is enabled")
        var checkingInReport: Bool?
        c.checkNow(now: now) { _ in checkingInReport = c.isChecking }
        check(b.requests.count == 1, "Check Now asks once with automatic \(automatic)")
        check(c.isChecking, "the button is disabled while the check runs")
        b.answer(UpdateResponse(status: 200, body: json("v1.6.0")))
        check(checkingInReport == false, "the button is enabled again when the outcome shows")
        check(c.available?.version == AppVersion("1.6.0"), "Check Now sets the usual update notice")
        c.checkNow(now: now)
        b.answer(nil)
        check(!c.isChecking, "a failed check enables the button again")
        check(d.data(forKey: "settings.v1") == stored
              && ShadeSettings.decoded(from: d.data(forKey: "settings.v1")!).checkForUpdates == automatic,
              "Check Now leaves the stored toggle \(automatic)")
    }

    // Simulated answers, for checks without the network.
    let sim = SimulatedUpdateBackend(version: "9.9.9")
    var simulated: UpdateRelease?
    sim.fetchLatest(userAgent: "x") { simulated = $0.flatMap(UpdateCheck.release(from:)) }
    check(simulated?.version == AppVersion("9.9.9"), "simulated latest version parses like a real answer")

    // Settings: off by default (opt-in), and older saved settings load with it off.
    check(!ShadeSettings().checkForUpdates, "automatic check is off by default")
    let old = Data(#"{"veil": 0.5}"#.utf8)
    let loaded = ShadeSettings.decoded(from: old)
    check(!loaded.checkForUpdates && loaded.veil == 0.5, "settings saved before the toggle existed load with it off")
    var on = ShadeSettings(); on.checkForUpdates = true
    check(ShadeSettings.decoded(from: try! JSONEncoder().encode(on)).checkForUpdates, "turning it on is kept")
}
