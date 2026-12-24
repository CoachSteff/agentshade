import Foundation

/// The quick folder walk finds exactly what the `FileManager` walk it replaced found (B-062).
func folderWalkTests() {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("agentshade-walk-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }
    let now = Date()
    func write(_ path: String, age: TimeInterval) {
        let url = root.appendingPathComponent(path)
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? Data("{}\n".utf8).write(to: url)
        try? fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
    }
    func hide(_ path: String) {
        var url = root.appendingPathComponent(path)
        var v = URLResourceValues(); v.isHidden = true
        try? url.setResourceValues(v)
    }

    write("ws/a/sessions/new/session.jsonl", age: 10)
    write("ws/a/sessions/old/session.jsonl", age: 9000)
    write("ws/b/sessions/né w·1/session.jsonl", age: 20)
    write("ws/b/sessions/.dot/session.jsonl", age: 5)
    write("ws/b/sessions/flagged/session.jsonl", age: 5)
    hide("ws/b/sessions/flagged")
    write("ws/b/sessions/empty/other.txt", age: 5)
    write("ws/plain-file", age: 5)
    write("p/one/x.jsonl", age: 10)
    write("p/one/y.tar.jsonl", age: 10)
    write("p/one/z.JSONL", age: 10)
    write("p/one/jsonl", age: 10)
    write("p/one/.hidden.jsonl", age: 10)
    write("p/one/flag.jsonl", age: 10)
    hide("p/one/flag.jsonl")
    write("p/one/deep/w.jsonl", age: 10)
    write("p/two/old.jsonl", age: 7200)
    try? fm.createDirectory(at: root.appendingPathComponent("p/two/folder.jsonl"), withIntermediateDirectories: true)
    try? fm.createSymbolicLink(at: root.appendingPathComponent("p/two/link.jsonl"), withDestinationURL: root.appendingPathComponent("p/two/old.jsonl"))
    try? fm.createSymbolicLink(at: root.appendingPathComponent("p/linked"), withDestinationURL: root.appendingPathComponent("p/one"))
    // `~/.claude` kept in a dotfiles folder, and only its last folder linked.
    write("dotfiles/claude/projects/proj/s.jsonl", age: 10)
    try? fm.createDirectory(at: root.appendingPathComponent("home"), withIntermediateDirectories: true)
    try? fm.createSymbolicLink(at: root.appendingPathComponent("home/.claude"), withDestinationURL: root.appendingPathComponent("dotfiles/claude"))
    try? fm.createSymbolicLink(at: root.appendingPathComponent("home/projects"), withDestinationURL: root.appendingPathComponent("dotfiles/claude/projects"))

    /// The walk as it was up to 1.9.2.
    func reference(_ root: URL, _ pattern: [String], _ newerThan: Date) -> [String: Date] {
        var level = [root]
        for (i, part) in pattern.enumerated() {
            var next: [URL] = []
            for dir in level {
                if !part.contains("*") { next.append(dir.appendingPathComponent(part)); continue }
                guard let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey], options: [.skipsHiddenFiles]) else { continue }
                let ext = part.hasPrefix("*.") ? String(part.dropFirst(2)) : nil
                for u in items {
                    if let ext { if u.pathExtension == ext { next.append(u) } } else if i != pattern.count - 1 { next.append(u) }
                }
            }
            level = next
        }
        var out: [String: Date] = [:]
        for u in level {
            if let d = (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, d > newerThan { out[u.path] = d }
        }
        return out
    }

    let cutoff = now.addingTimeInterval(-3600)
    for (folder, pattern, count) in [("ws", ["*", "sessions", "*", "session.jsonl"], 2), ("p", ["*", "*.jsonl"], 4), ("p/one", ["*.jsonl"], 2), ("nowhere", ["*", "*.jsonl"], 0),
                                    // As up to 1.9.2: a link above the folder is followed, the folder itself as a link is not, nor is a linked project ("p/linked").
                                    ("home/.claude/projects", ["*", "*.jsonl"], 1), ("home/projects", ["*", "*.jsonl"], 0)] as [(String, [String], Int?)] {
        let url = root.appendingPathComponent(folder)
        let found = Dictionary(uniqueKeysWithValues: FolderWalk.files(in: url.path, pattern: pattern, newerThan: cutoff).map { ($0.path, $0.modified) })
        let before = reference(url, pattern, cutoff)
        check(Set(found.keys) == Set(before.keys), "folder walk: \(folder) finds the same files, got \(found.keys.sorted()) instead of \(before.keys.sorted())")
        check(found.allSatisfy { path, date in before[path].map { abs($0.timeIntervalSince(date)) < 0.001 } ?? false }, "folder walk: \(folder) reads the same dates")
        if let count { check(found.count == count, "folder walk: \(folder) finds \(count), got \(found.count)") }
    }
}
