import Foundation

/// Finds recently written files in folders with thousands of old ones. The scanner asks every two seconds, and a heavy
/// user has ten thousand session folders, so this asks macOS for each file's date directly and makes nothing for the
/// files that are too old; the same walk with `FileManager` and `URL` took most of the scan's time (B-062).
enum FolderWalk {
    /// Files under `root` matching the components in `pattern` ("*", "*.ext" or a literal name) and written after `newerThan`.
    /// Hidden files and folders only count where the pattern names them. As `FileManager` did, this
    /// follows links above `root` (`~/.claude` in a dotfiles folder) and returns the real path, but not `root` itself as a link
    /// or linked folders inside it.
    static func files(in root: String, pattern: [String], newerThan: Date) -> [(path: String, modified: Date)] {
        var out: [(path: String, modified: Date)] = []
        let name = (root as NSString).lastPathComponent
        guard let parent = realpath((root as NSString).deletingLastPathComponent, nil) else { return [] }
        defer { free(parent) }
        walk(String(cString: parent) + "/" + name, pattern[...], newerThan, &out)
        return out
    }

    private static func walk(_ path: String, _ pattern: ArraySlice<String>, _ newerThan: Date, _ out: inout [(path: String, modified: Date)]) {
        guard let part = pattern.first else {
            if let info = status(path), info.modified > newerThan { out.append((path, info.modified)) }
            return
        }
        let rest = pattern.dropFirst()
        guard part.contains("*") else { return walk(path + "/" + part, rest, newerThan, &out) }
        let suffix = part.hasPrefix("*.") ? String(part.dropFirst()) : ""
        for name in names(in: path, endingIn: suffix, folders: !rest.isEmpty) {
            let found = out.count
            let item = path + "/" + name
            walk(item, rest, newerThan, &out)
            // The Finder's hidden flag matters only for the few that matched, so only those are asked for it.
            if out.count > found, status(item)?.hidden == true { out.removeSubrange(found...) }
        }
    }

    /// The names in a folder without the dot files; `folders` leaves out plain files, which have nothing in them.
    private static func names(in path: String, endingIn suffix: String, folders: Bool) -> [String] {
        let folder = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard folder >= 0 else { return [] }
        guard let dir = fdopendir(folder) else { close(folder); return [] }
        defer { closedir(dir) }
        var out: [String] = []
        while let entry = readdir(dir) {
            if folders && entry.pointee.d_type == DT_REG { continue }
            let name = withUnsafeBytes(of: &entry.pointee.d_name) { String(decoding: $0.prefix(Int(entry.pointee.d_namlen)), as: UTF8.self) }
            if name.hasPrefix(".") || (!suffix.isEmpty && !name.hasSuffix(suffix)) { continue }
            out.append(name)
        }
        return out
    }

    /// A link counts as itself, not as what it points to.
    private static func status(_ path: String) -> (modified: Date, hidden: Bool)? {
        var st = stat()
        guard lstat(path, &st) == 0 else { return nil }
        let seconds = Double(st.st_mtimespec.tv_sec) - Date.timeIntervalBetween1970AndReferenceDate
        return (Date(timeIntervalSinceReferenceDate: seconds + Double(st.st_mtimespec.tv_nsec) / 1e9), st.st_flags & UInt32(UF_HIDDEN) != 0)
    }
}
