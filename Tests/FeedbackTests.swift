import Foundation

func feedbackTests() {
    let url = Feedback.bugReportURL(appVersion: "1.7.0", macOSVersion: "27.0")
    check(url.absoluteString == "https://github.com/CoachSteff/feedback/issues/new?template=bug-report-agentshade.yml&labels=bug,agentshade&app=Agentshade&app-version=1.7.0&macos-version=27.0",
          "bug report URL: \(url)")

    let odd = Feedback.bugReportURL(appVersion: "1.7 (beta)&x=#+", macOSVersion: "?")
    check(odd.absoluteString.hasSuffix("&app-version=1.7%20%28beta%29%26x%3D%23%2B&macos-version=%3F"), "versions are encoded: \(odd)")

    check(Feedback.versionString(OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)) == "27.0", "x.0")
    check(Feedback.versionString(OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 1)) == "27.0.1", "x.0.1")

    let info = AboutInfo(info: ["CFBundleShortVersionString": "9.8.7"])
    let query = URLComponents(url: Feedback.bugReportURL(for: info), resolvingAgainstBaseURL: false)?.queryItems ?? []
    check(query.contains(URLQueryItem(name: "app-version", value: "9.8.7")), "takes the bundle's version")
}
