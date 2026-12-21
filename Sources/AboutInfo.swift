import AppKit

/// The facts the About panel (menu) and the About pane (Settings) both show, in one place.
/// Name, version, build and copyright come from the bundle's info dictionary, which `build.sh` writes.
struct AboutInfo {
    struct Link: Equatable {
        let title: String
        let display: String
        let url: URL
    }

    let name: String
    let version: String
    let build: String
    let copyright: String

    init(info: [String: Any]) {
        name = info["CFBundleName"] as? String ?? "Agentshade"
        version = info["CFBundleShortVersionString"] as? String ?? "?"
        build = info["CFBundleVersion"] as? String ?? "?"
        copyright = info["NSHumanReadableCopyright"] as? String ?? "© 2026 Steff Vanhaverbeke"
    }

    static var current: AboutInfo { AboutInfo(info: Bundle.main.infoDictionary ?? [:]) }

    /// The bundle's icon (AppIcon.icns, drawn by `AppIcon` at build time).
    var icon: NSImage { NSApp.applicationIconImage }
    var versionLine: String { "Version \(version) (\(build))" }

    static let tagline = "A screen shade for while your agents work: a glowing brain inside rings of models, harnesses and sessions."
    static let signaturePrefix = "Designed by"
    static var signature: String { "\(signaturePrefix) \(designer.title)" }
    static let licence = "Free software under the GNU General Public License, version 3 or later. You may use, study, share and change it, as long as what you share stays under the same licence."

    static let designer = Link(title: "CoachSteff", display: "coachsteff.live",
                               url: URL(string: "https://coachsteff.live")!)
    static let source = Link(title: "Source code", display: "github.com/CoachSteff/agentshade",
                             url: URL(string: "https://github.com/CoachSteff/agentshade")!)
    static let licenceLink = Link(title: "Licence", display: "GPL-3.0-or-later",
                                  url: URL(string: "https://github.com/CoachSteff/agentshade/blob/main/LICENSE")!)

    /// The credits text of the menu's About panel, paragraph by paragraph.
    static var credits: String {
        """
        \(tagline)

        \(signature) (\(designer.display)).

        \(licence)

        \(source.title): \(source.display)
        """
    }
}
