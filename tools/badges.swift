// Generates the badges in README.md and the pills on the website from one list, so both stay in step,
// and writes the version into the press page.
//
//   swift tools/badges.swift           rewrite the blocks
//   swift tools/badges.swift --check   exit 1 when a block differs (run by ./test.sh)
//
// Each block sits between "<!-- badges:start -->" and "<!-- badges:end -->"; on the press page the markers
// say "version". The release version comes from VERSION in build.sh. After a version bump, run
// tools/press-kit.sh too: the zip holds the same facts. Icons: Simple Icons 16.41.0, CC0-1.0
// (https://simpleicons.org); the marks themselves belong to Apple.
import Foundation

struct Badge {
    let label: String
    let value: String
    let alt: String
    let shieldsColor: String          // colour name or hex for shields.io
    var logo: String? = nil           // key in `icons`
    var readmeLink: String? = nil     // relative to the repository root
    var readmeImage: String? = nil    // overrides the static shields URL
    var siteLink: String? = nil
    var lineBreakAfter = false
}

let repo = "https://github.com/CoachSteff/agentshade"

func version() -> String {
    let build = (try? String(contentsOfFile: "build.sh", encoding: .utf8)) ?? ""
    for line in build.split(separator: "\n") where line.hasPrefix("VERSION=") {
        return line.dropFirst("VERSION=".count).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
    }
    fatalError("VERSION= not found in build.sh")
}

let badges: [Badge] = [
    Badge(label: "release", value: "v\(version())", alt: "Release", shieldsColor: "blue",
          readmeLink: "\(repo)/releases",
          readmeImage: "https://img.shields.io/github/v/release/CoachSteff/agentshade?label=release",
          siteLink: "\(repo)/releases"),
    Badge(label: "macOS code", value: "GPL-3.0-or-later", alt: "Licence of the code: GPL-3.0-or-later", shieldsColor: "blue",
          readmeLink: "LICENSE", siteLink: "\(repo)/blob/main/LICENSE"),
    Badge(label: "brand", value: "all rights reserved", alt: "Brand: all rights reserved", shieldsColor: "393939",
          readmeLink: "TRADEMARKS.md", siteLink: "\(repo)/blob/main/TRADEMARKS.md"),
    Badge(label: "purpose", value: "educational example (macOS)", alt: "Purpose of the macOS code: educational example", shieldsColor: "393939",
          readmeLink: "CONTRIBUTING.md", siteLink: "\(repo)/blob/main/CONTRIBUTING.md"),
    Badge(label: "contributions", value: "not accepted", alt: "Contributions: not accepted", shieldsColor: "393939",
          readmeLink: "CONTRIBUTING.md", siteLink: "\(repo)/blob/main/CONTRIBUTING.md", lineBreakAfter: true),
    Badge(label: "macOS", value: "15+", alt: "macOS 15+", shieldsColor: "000000", logo: "apple"),
    Badge(label: "Swift", value: "SwiftUI", alt: "Swift and SwiftUI", shieldsColor: "F05138", logo: "swift"),
    Badge(label: "changelog", value: "keep a changelog", alt: "Keep a Changelog", shieldsColor: "393939",
          readmeLink: "CHANGELOG.md", siteLink: "\(repo)/blob/main/CHANGELOG.md"),
]

let icons: [String: String] = [
    "apple": "M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701",
    "swift": "M7.508 0c-.287 0-.573 0-.86.002-.241.002-.483.003-.724.01-.132.003-.263.009-.395.015A9.154 9.154 0 0 0 4.348.15 5.492 5.492 0 0 0 2.85.645 5.04 5.04 0 0 0 .645 2.848c-.245.48-.4.972-.495 1.5-.093.52-.122 1.05-.136 1.576a35.2 35.2 0 0 0-.012.724C0 6.935 0 7.221 0 7.508v8.984c0 .287 0 .575.002.862.002.24.005.481.012.722.014.526.043 1.057.136 1.576.095.528.25 1.02.495 1.5a5.03 5.03 0 0 0 2.205 2.203c.48.244.97.4 1.498.495.52.093 1.05.124 1.576.138.241.007.483.009.724.01.287.002.573.002.86.002h8.984c.287 0 .573 0 .86-.002.241-.001.483-.003.724-.01a10.523 10.523 0 0 0 1.578-.138 5.322 5.322 0 0 0 1.498-.495 5.035 5.035 0 0 0 2.203-2.203c.245-.48.4-.972.495-1.5.093-.52.124-1.05.138-1.576.007-.241.009-.481.01-.722.002-.287.002-.575.002-.862V7.508c0-.287 0-.573-.002-.86a33.662 33.662 0 0 0-.01-.724 10.5 10.5 0 0 0-.138-1.576 5.328 5.328 0 0 0-.495-1.5A5.039 5.039 0 0 0 21.152.645 5.32 5.32 0 0 0 19.654.15a10.493 10.493 0 0 0-1.578-.138 34.98 34.98 0 0 0-.722-.01C17.067 0 16.779 0 16.492 0H7.508zm6.035 3.41c4.114 2.47 6.545 7.162 5.549 11.131-.024.093-.05.181-.076.272l.002.001c2.062 2.538 1.5 5.258 1.236 4.745-1.072-2.086-3.066-1.568-4.088-1.043a6.803 6.803 0 0 1-.281.158l-.02.012-.002.002c-2.115 1.123-4.957 1.205-7.812-.022a12.568 12.568 0 0 1-5.64-4.838c.649.48 1.35.902 2.097 1.252 3.019 1.414 6.051 1.311 8.197-.002C9.651 12.73 7.101 9.67 5.146 7.191a10.628 10.628 0 0 1-1.005-1.384c2.34 2.142 6.038 4.83 7.365 5.576C8.69 8.408 6.208 4.743 6.324 4.86c4.436 4.47 8.528 6.996 8.528 6.996.154.085.27.154.36.213.085-.215.16-.437.224-.668.708-2.588-.09-5.548-1.893-7.992z",
]

func shieldsPart(_ s: String) -> String {
    s.replacingOccurrences(of: "-", with: "--").replacingOccurrences(of: "_", with: "__")
        .addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(CharacterSet(charactersIn: "-_.~")))!
}

func escape(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
}

func readmeBlock() -> String {
    var lines: [String] = []
    for b in badges {
        var url = b.readmeImage ?? "https://img.shields.io/badge/\(shieldsPart(b.label))-\(shieldsPart(b.value))-\(b.shieldsColor)"
        if let logo = b.logo { url += "?logo=\(logo)&logoColor=white" }
        let img = "<img alt=\"\(escape(b.alt))\" src=\"\(url)\">"
        lines.append("  " + (b.readmeLink.map { "<a href=\"\($0)\">\(img)</a>" } ?? img))
        if b.lineBreakAfter { lines.append("  <br>") }
    }
    return lines.joined(separator: "\n")
}

func siteBlock() -> String {
    var items: [String] = []
    for b in badges {
        let icon = b.logo.flatMap { icons[$0] }.map {
            "<svg viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"\($0)\"/></svg>"
        } ?? ""
        let inner = "<span class=\"pill-label\">\(icon)\(escape(b.label))</span><span class=\"pill-value\">\(escape(b.value))</span>"
        let title = escape(b.alt)
        items.append(b.siteLink.map {
            "<li><a class=\"pill\" href=\"\($0)\" title=\"\(title)\">\(inner)</a></li>"
        } ?? "<li><span class=\"pill\" title=\"\(title)\">\(inner)</span></li>")
    }
    // One list on the site; it wraps on its own. `lineBreakAfter` only shapes the README.
    return "      <ul class=\"pills\" aria-label=\"Project facts\">\n" + items.map { "        " + $0 }.joined(separator: "\n") + "\n      </ul>"
}

/// The version line in the facts on website/press/index.html.
func pressBlock() -> String { "        <li>Version: \(version())</li>" }

/// Returns `text` with the block between the `marker` comments replaced by `block`, keeping the markers' own lines.
func replacing(_ text: String, with block: String, marker: String, file: String) -> String {
    let start = "<!-- \(marker):start -->", end = "<!-- \(marker):end -->"
    guard let a = text.range(of: start), let b = text.range(of: end, range: a.upperBound..<text.endIndex) else {
        FileHandle.standardError.write("\(file): \(marker) markers not found\n".data(using: .utf8)!)
        exit(2)
    }
    let afterStart = text[a.upperBound...].firstIndex(of: "\n").map { text.index(after: $0) } ?? a.upperBound
    let beforeEnd = text[..<b.lowerBound].lastIndex(of: "\n").map { text.index(after: $0) } ?? b.lowerBound
    return String(text[..<afterStart]) + block + "\n" + String(text[beforeEnd...])
}

let check = CommandLine.arguments.contains("--check")
var stale: [String] = []
for (file, marker, block) in [("README.md", "badges", readmeBlock()), ("website/index.html", "badges", siteBlock()),
                              ("website/press/index.html", "version", pressBlock())] {
    let old = try String(contentsOfFile: file, encoding: .utf8)
    let new = replacing(old, with: block, marker: marker, file: file)
    if new == old { continue }
    if check { stale.append(file) } else { try new.write(toFile: file, atomically: true, encoding: .utf8); print("Updated \(file)") }
}
if check {
    if stale.isEmpty { print("Badges in step") } else {
        print("Badges out of step in \(stale.joined(separator: ", ")); run: swift tools/badges.swift")
        exit(1)
    }
}
