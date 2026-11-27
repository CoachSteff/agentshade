import Foundation
import Observation

/// The night sky behind the rings: every note in a Markdown vault (LeftBrain, any Obsidian vault) is a star.
/// Each top-level folder is a constellation whose lines are the real links between its notes;
/// the biggest folder, usually a log, becomes a Milky Way band ordered from oldest to newest.
struct Sky: Equatable {
    struct Star: Equatable {
        var x: Double, y: Double          // screen space: height = 1, centre = 0, half width ≈ 0.8
        var size: Double
        var brightness: Double
        var group: Int
        var modified: Date
        var twinkle: Int                  // which of four twinkle phases it follows
    }
    struct Group: Equatable {
        var name: String
        var count: Int
        var x: Double, y: Double, radius: Double
        var band: Bool
        var hex: String
        var path: String = ""
        var newest: Date = .distantPast
    }
    var name: String
    var stars: [Star] = []
    var groups: [Group] = []
    var lines: [(Int, Int)] = []
    var total: Int { stars.count }

    static func == (a: Sky, b: Sky) -> Bool {
        a.name == b.name && a.stars == b.stars && a.groups == b.groups && a.lines.count == b.lines.count
    }
}

final class VaultReader: @unchecked Sendable {
    private var linkCache: [String: (Date, [String])] = [:]

    // Constellation spots, biggest folder first: clear of the Milky Way, the clock (top left) and the legend (bottom left).
    private static let anchors: [(Double, Double)] = [(-0.64, -0.08), (0.64, 0.1), (0.66, 0.38), (-0.6, -0.33),
                                                       (0.7, -0.45), (0.44, 0.45), (-0.44, 0.46), (0.0, -0.47)]
    private static let tints = ["A9BEFF", "FFD9B0", "B8F2E2", "E4BDFF", "FFC2CF", "CDE8FF", "F4F0C0", "C9C9FF"]

    func read(_ root: URL) -> Sky? {
        let fm = FileManager.default
        guard let walker = fm.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
                                         options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return nil }
        struct Note { var path: String; var rel: [String]; var modified: Date; var size: Int }
        var notes: [Note] = []
        let skip: Set<String> = ["_templates", "templates", "handover", "scripts", "node_modules", "attachments"]
        for case let url as URL in walker {
            if skip.contains(url.lastPathComponent.lowercased()) { walker.skipDescendants(); continue }
            guard url.pathExtension.lowercased() == "md" else { continue }
            let v = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            let rel = Array(url.pathComponents.dropFirst(root.pathComponents.count))
            notes.append(Note(path: url.path, rel: rel, modified: v?.contentModificationDate ?? .distantPast, size: v?.fileSize ?? 0))
        }
        guard !notes.isEmpty else { return nil }

        // Group by top folder; a folder holding only subfolders (like _CONTEXT) splits into those.
        let vaultName = root.lastPathComponent
        let topHasFiles = Set(notes.filter { $0.rel.count == 2 }.map { $0.rel[0] })
        func key(_ n: Note) -> String {
            if n.rel.count == 1 { return vaultName }
            if n.rel.count >= 3 && !topHasFiles.contains(n.rel[0]) { return n.rel[1] }
            return n.rel[0]
        }
        var byGroup: [String: [Note]] = [:]
        for n in notes { byGroup[key(n), default: []].append(n) }
        // Tiny groups would only clutter the sky; they join the vault's own constellation.
        for (k, list) in byGroup where list.count < 3 && k != vaultName {
            byGroup[vaultName, default: []] += list
            byGroup[k] = nil
        }
        let ordered = byGroup.sorted { $0.value.count > $1.value.count }
        let biggest = ordered.first!
        let hasBand = biggest.value.count >= 200 && Double(biggest.value.count) > Double(notes.count) * 0.4

        func folder(_ k: String) -> String {
            if k == vaultName { return root.path }
            if let n = byGroup[k]?.first, n.rel.count >= 3, n.rel[1] == k { return root.appendingPathComponent(n.rel[0]).appendingPathComponent(k).path }
            return root.appendingPathComponent(k).path
        }
        var sky = Sky(name: vaultName)
        var index: [String: Int] = [:]
        var anchor = 0
        for (gi, (name, list)) in ordered.enumerated() {
            let band = hasBand && gi == 0
            // Newest notes sit nearest the heart of their constellation (or the bright end of the band).
            let sorted = list.sorted { $0.modified > $1.modified }
            var g = SeededRandom(seed: name.utf8.reduce(5381) { ($0 &* 33) &+ UInt64($1) })
            let label = name.trimmingCharacters(in: CharacterSet(charactersIn: "_")).replacingOccurrences(of: "-", with: " ").uppercased()
            if band {
                sky.groups.append(Sky.Group(name: label, count: list.count, x: 0.62, y: -0.34, radius: 0, band: true, hex: "C7D6FF",
                                            path: folder(name), newest: sorted.first?.modified ?? .distantPast))
                let n = Double(sorted.count)
                for (i, note) in sorted.enumerated() {
                    // Along a diagonal from lower left (oldest) to upper right (newest), with a gentle wave.
                    let t = 1 - Double(i) / max(1, n - 1)
                    let along = -0.95 + t * 1.9
                    let wave = 0.05 * sin(along * 3.1)
                    let spread = gauss(&g) * (0.035 + 0.03 * (1 - abs(along)))
                    let (ca, sa) = (cos(-0.42), sin(-0.42))
                    let x = along * ca - (wave + spread) * sa, y = along * sa + (wave + spread) * ca + 0.04
                    index[note.path] = sky.stars.count
                    sky.stars.append(Sky.Star(x: x, y: y, size: 0.5 + g.next() * 0.6 + sizeBoost(note.size) * 0.3,
                                              brightness: 0.28 + 0.4 * t, group: gi, modified: note.modified, twinkle: Int(g.next() * 4)))
                }
            } else {
                let (ax, ay) = Self.anchors[min(anchor, Self.anchors.count - 1)]
                anchor += 1
                let radius = min(0.15, 0.03 + 0.011 * sqrt(Double(list.count)))
                sky.groups.append(Sky.Group(name: label, count: list.count, x: ax, y: ay, radius: radius, band: false,
                                            hex: Self.tints[(gi) % Self.tints.count], path: folder(name), newest: sorted.first?.modified ?? .distantPast))
                for (i, note) in sorted.enumerated() {
                    let rank = Double(i) / max(1, Double(sorted.count - 1))
                    let r = radius * (0.15 + 0.85 * sqrt(rank)) * (0.75 + g.next() * 0.5)
                    let a = g.next() * 2 * .pi
                    index[note.path] = sky.stars.count
                    sky.stars.append(Sky.Star(x: ax + cos(a) * r, y: ay + sin(a) * r * 0.9, size: 0.9 + sizeBoost(note.size),
                                              brightness: 0.55 + 0.4 * (1 - rank), group: gi, modified: note.modified,
                                              twinkle: Int(g.next() * 4)))
                }
            }
        }

        // Constellation lines: links between notes of the same group, outside the band.
        var seen = Set<String>()
        for n in notes {
            guard let i = index[n.path], !sky.groups[sky.stars[i].group].band else { continue }
            for target in links(n.path, modified: n.modified) {
                guard let j = index[target], sky.stars[j].group == sky.stars[i].group, i != j else { continue }
                let k = "\(min(i, j))-\(max(i, j))"
                if seen.insert(k).inserted { sky.lines.append((i, j)) }
            }
        }
        return sky
    }

    private func sizeBoost(_ bytes: Int) -> Double { min(1.4, log10(max(100, Double(bytes))) - 2) * 0.6 }

    private func gauss(_ g: inout SeededRandom) -> Double {
        let u = max(1e-6, g.next()), v = g.next()
        return sqrt(-2 * log(u)) * cos(2 * .pi * v)
    }

    /// Relative Markdown links `[text](other.md)` in a note, resolved to absolute paths.
    private func links(_ path: String, modified: Date) -> [String] {
        if let (m, l) = linkCache[path], m == modified { return l }
        let dir = (path as NSString).deletingLastPathComponent
        var out: [String] = []
        if let text = try? String(contentsOfFile: path, encoding: .utf8) {
            var rest = text[...]
            while let r = rest.range(of: "](") {
                rest = rest[r.upperBound...]
                guard let close = rest.firstIndex(of: ")") else { break }
                var target = String(rest[..<close])
                rest = rest[close...]
                if let hash = target.firstIndex(of: "#") { target = String(target[..<hash]) }
                guard target.hasSuffix(".md"), !target.contains("://") else { continue }
                target = target.replacingOccurrences(of: "%20", with: " ")
                out.append(((dir as NSString).appendingPathComponent(target) as NSString).standardizingPath)
            }
        }
        linkCache[path] = (modified, out)
        return out
    }
}

@MainActor @Observable
final class VaultMonitor {
    private(set) var sky: Sky?
    var path: String? { didSet { if path != oldValue { refresh() } } }
    private let reader = VaultReader()
    private let queue = DispatchQueue(label: "agentshade.vault", qos: .utility)
    private var timer: Timer?

    /// LeftBrain when it is there; otherwise nothing until a vault is chosen in Settings.
    static var defaultPath: String? {
        let p = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Developer/LeftBrain").path
        return FileManager.default.fileExists(atPath: p) ? p : nil
    }

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func refresh() {
        guard let path else { sky = nil; return }
        queue.async { [reader] in
            let sky = reader.read(URL(fileURLWithPath: path))
            Task { @MainActor [weak self] in if self?.sky != sky { self?.sky = sky } }
        }
    }
}
