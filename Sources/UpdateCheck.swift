import Foundation
import Observation

/// A release version such as `1.6.0`, read from a tag like `v1.6.0`, `1.6` or `1.6.0-beta.1`.
/// Two parts count as a zero patch; a prerelease is lower than the release it leads up to.
struct AppVersion: Comparable, CustomStringConvertible {
    let numbers: [Int]          // always three: major, minor, patch
    let prerelease: String?
    let display: String         // as written, without the leading v

    init?(_ text: String) {
        var s = Substring(text)
        if s.first == "v" || s.first == "V" { s = s.dropFirst() }
        let display = String(s)
        var pre: String?
        if let dash = s.firstIndex(of: "-") {
            let suffix = s[s.index(after: dash)...]
            let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: ".-"))
            guard !suffix.isEmpty, suffix.unicodeScalars.allSatisfy({ $0.isASCII && allowed.contains($0) }) else { return nil }
            pre = String(suffix)
            s = s[..<dash]
        }
        let parts = s.split(separator: ".", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count),
              parts.allSatisfy({ !$0.isEmpty && $0.count <= 9 && $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) })
        else { return nil }
        numbers = parts.map { Int($0)! } + (parts.count == 2 ? [0] : [])
        prerelease = pre
        self.display = display
    }

    var description: String { display }

    static func == (a: AppVersion, b: AppVersion) -> Bool { a.numbers == b.numbers && a.prerelease == b.prerelease }

    static func < (a: AppVersion, b: AppVersion) -> Bool {
        if a.numbers != b.numbers { return a.numbers.lexicographicallyPrecedes(b.numbers) }
        switch (a.prerelease, b.prerelease) {
        case (nil, _): return false
        case (_, nil): return true
        case let (x?, y?):
            // Semantic-versioning order: dot-separated, numbers as numbers, numbers before words.
            let xs = x.split(separator: "."), ys = y.split(separator: ".")
            for (p, q) in zip(xs, ys) where p != q {
                switch (Int(p), Int(q)) {
                case let (m?, n?): return m < n
                case (.some, nil): return true
                case (nil, .some): return false
                default: return p < q
                }
            }
            return xs.count < ys.count
        }
    }
}

/// The latest release as GitHub reports it: its version and its release page.
struct UpdateRelease: Equatable {
    let version: AppVersion
    let url: URL
}

/// What came back from the network: the HTTP status and the body.
struct UpdateResponse {
    let status: Int
    let body: Data
}

/// The pure decisions behind the update notice, with no network and no UI.
enum UpdateCheck {
    static let interval: TimeInterval = 86_400

    /// Reads `tag_name` and `html_url` from a 200 answer. Anything else, including a release page that is not
    /// this repository's on github.com, gives nil, so a bad answer changes nothing.
    static func release(from response: UpdateResponse) -> UpdateRelease? {
        guard response.status == 200,
              let object = try? JSONSerialization.jsonObject(with: response.body) as? [String: Any],
              let tag = object["tag_name"] as? String, let version = AppVersion(tag),
              let page = object["html_url"] as? String, let url = URL(string: page),
              url.scheme == "https", url.host == "github.com",
              url.path.hasPrefix("/CoachSteff/agentshade/")
        else { return nil }
        return UpdateRelease(version: version, url: url)
    }

    /// The tag's version when it is strictly newer than the running version, else nil.
    static func newer(tag: String, than current: String) -> AppVersion? {
        guard let latest = AppVersion(tag), let running = AppVersion(current), latest > running else { return nil }
        return latest
    }

    /// Due when never checked, a day or more ago, or when the stored time lies in the future (the clock moved back).
    static func isDue(lastCheck: Date?, now: Date) -> Bool {
        guard let lastCheck else { return true }
        let age = now.timeIntervalSince(lastCheck)
        return age >= interval || age < 0
    }
}

/// The network call the checker needs, so tests and launch arguments can answer it instead.
@MainActor
protocol UpdateBackend: AnyObject {
    /// Calls back with the status and body, or nil when there was no answer (offline, timeout).
    func fetchLatest(userAgent: String, completion: @escaping @MainActor (UpdateResponse?) -> Void)
}

/// Production backend: one GET to GitHub's public API. No cookies, no cache, no account, nothing but the request.
@MainActor
final class GitHubUpdateBackend: UpdateBackend {
    nonisolated static let url = URL(string: "https://api.github.com/repos/CoachSteff/agentshade/releases/latest")!
    nonisolated static let timeout: TimeInterval = 15

    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout
        config.httpShouldSetCookies = false
        config.urlCache = nil
        return URLSession(configuration: config)
    }()

    nonisolated static func request(userAgent: String) -> URLRequest {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpMethod = "GET"
        request.httpShouldHandleCookies = false
        // GitHub refuses API requests without a User-Agent.
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        return request
    }

    func fetchLatest(userAgent: String, completion: @escaping @MainActor (UpdateResponse?) -> Void) {
        session.dataTask(with: Self.request(userAgent: userAgent)) { data, response, _ in
            let answer = (response as? HTTPURLResponse).map { UpdateResponse(status: $0.statusCode, body: data ?? Data()) }
            Task { @MainActor in completion(answer) }
        }.resume()
    }
}

/// Answers at once with a release of the given version, for `-simulatedLatestVersion 9.9.9`. No network.
@MainActor
final class SimulatedUpdateBackend: UpdateBackend {
    let version: String
    init(version: String) { self.version = version }

    func fetchLatest(userAgent: String, completion: @escaping @MainActor (UpdateResponse?) -> Void) {
        let tag = "v\(version)"
        let body = try? JSONSerialization.data(withJSONObject: [
            "tag_name": tag, "html_url": "https://github.com/CoachSteff/agentshade/releases/tag/\(tag)"])
        completion(UpdateResponse(status: 200, body: body ?? Data()))
    }
}

/// Holds the update notice. Checks once a day when automatic checks are on, and whenever asked from the menu or Settings.
/// A failed check, a non-200 answer or bad JSON leaves the notice as it was.
@MainActor @Observable
final class UpdateChecker {
    enum Outcome { case available(UpdateRelease), upToDate, failed }

    static let lastCheckKey = "updateLastCheck"

    private(set) var available: UpdateRelease?
    /// A check you asked for is waiting for its answer; Settings disables its button meanwhile.
    private(set) var isChecking = false

    @ObservationIgnored private let current: AppVersion?
    @ObservationIgnored private let userAgent: String
    @ObservationIgnored private let backend: UpdateBackend
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let persist: Bool

    init(currentVersion: String, userAgentVersion: String, backend: UpdateBackend,
         defaults: UserDefaults = .standard, persist: Bool = true) {
        current = AppVersion(currentVersion)
        userAgent = "Agentshade/\(userAgentVersion)"
        self.backend = backend
        self.defaults = defaults
        self.persist = persist
    }

    /// The checker the app uses. Testing aids: `-simulatedAppVersion 1.5.0` pretends to run that version;
    /// `-simulatedLatestVersion 9.9.9` answers with that release instead of asking GitHub, and stores nothing.
    static func forApp(defaults: UserDefaults = .standard) -> UpdateChecker {
        let bundle = AboutInfo.current.version
        let simulatedLatest = defaults.string(forKey: "simulatedLatestVersion")
        return UpdateChecker(currentVersion: defaults.string(forKey: "simulatedAppVersion") ?? bundle,
                             userAgentVersion: bundle,
                             backend: simulatedLatest.map { SimulatedUpdateBackend(version: $0) } ?? GitHubUpdateBackend(),
                             defaults: defaults, persist: simulatedLatest == nil)
    }

    var lastCheck: Date? { defaults.object(forKey: Self.lastCheckKey) as? Date }

    var menuTitle: String? { available.map { "Update to \($0.version.display) available…" } }

    /// The daily check: does nothing when automatic checks are off or the last check was less than a day ago.
    func checkIfDue(automatic: Bool, now: Date = Date()) {
        guard automatic, !persist || UpdateCheck.isDue(lastCheck: lastCheck, now: now) else { return }
        fetch(now: now, report: nil)
    }

    /// The menu item and Check Now in Settings: always checks, and reports the outcome.
    func checkNow(now: Date = Date(), report: (@MainActor (Outcome) -> Void)? = nil) {
        isChecking = true
        fetch(now: now) { [weak self] outcome in
            self?.isChecking = false
            report?(outcome)
        }
    }

    private func fetch(now: Date, report: (@MainActor (Outcome) -> Void)?) {
        // Stored when the request goes out, so a failing network still asks at most once a day.
        if persist { defaults.set(now, forKey: Self.lastCheckKey) }
        backend.fetchLatest(userAgent: userAgent) { [weak self] response in
            guard let self else { return }
            guard let release = response.flatMap(UpdateCheck.release(from:)) else { report?(.failed); return }
            if let current, release.version > current {
                available = release
                report?(.available(release))
            } else {
                available = nil
                report?(.upToDate)
            }
        }
    }
}
