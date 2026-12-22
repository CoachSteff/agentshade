import Foundation

/// The public feedback channel, a repository of its own: the code repository takes no issues.
/// The menu's "Send Feedback…" and the About pane's link both open a new bug report there.
enum Feedback {
    /// A new bug report with the app and the two versions filled in; GitHub prefills an issue form's text fields by their id.
    /// Agentshade has its own form there, with App filled in: GitHub does not prefill a dropdown.
    static func bugReportURL(appVersion: String, macOSVersion: String) -> URL {
        // Only the unreserved characters stay as they are.
        let plain = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        func encoded(_ value: String) -> String { value.addingPercentEncoding(withAllowedCharacters: plain) ?? "" }
        return URL(string: "https://github.com/CoachSteff/feedback/issues/new?template=bug-report-agentshade.yml&labels=bug,agentshade"
                   + "&app=Agentshade&app-version=\(encoded(appVersion))&macos-version=\(encoded(macOSVersion))")!
    }

    /// The way macOS writes its own version: "27.0", "27.0.1".
    static func versionString(_ v: OperatingSystemVersion) -> String {
        "\(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
    }

    static func bugReportURL(for info: AboutInfo) -> URL {
        bugReportURL(appVersion: info.version, macOSVersion: versionString(ProcessInfo.processInfo.operatingSystemVersion))
    }
}
