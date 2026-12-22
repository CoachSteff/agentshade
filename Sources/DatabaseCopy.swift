import Foundation
import SQLite3

/// Reads another app's SQLite database without ever opening it: a clone (free on APFS) of the database and its
/// write-ahead log is opened instead, so the app that owns it never meets a lock and recent writes still show.
/// Where cloning is impossible, the original is opened immutable, which takes no locks either but misses the log.
final class DatabaseCopy {
    private var db: OpaquePointer?
    private let folder: URL

    init?(of url: URL) {
        let fm = FileManager.default
        folder = fm.temporaryDirectory.appendingPathComponent("agentshade-db-\(UUID().uuidString)")
        let copy = folder.appendingPathComponent("copy.db").path
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // The log first: should a checkpoint fall in between, the database already holds what the log says.
        let log = clonefile(url.path + "-wal", copy + "-wal", 0) == 0 || errno == ENOENT
        var opened: Int32
        if log, clonefile(url.path, copy, 0) == 0 {
            opened = sqlite3_open_v2(copy, &db, SQLITE_OPEN_READONLY, nil)
        } else {
            var c = URLComponents(url: url, resolvingAgainstBaseURL: false)
            c?.queryItems = [URLQueryItem(name: "immutable", value: "1")]
            opened = sqlite3_open_v2(c?.string ?? "", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil)
        }
        if opened == SQLITE_OK { opened = sqlite3_exec(db, "SELECT 1 FROM sqlite_master LIMIT 1", nil, nil, nil) }
        if opened != SQLITE_OK { close(); return nil }
    }

    deinit { close() }

    private func close() {
        sqlite3_close(db)
        db = nil
        try? FileManager.default.removeItem(at: folder)
    }

    /// When the database last changed, its write-ahead log included.
    static func changed(_ url: URL) -> Date? {
        [url.path, url.path + "-wal"].compactMap {
            (try? FileManager.default.attributesOfItem(atPath: $0))?[.modificationDate] as? Date
        }.max()
    }

    /// The rows of a query, each column as text; nil when the query does not fit this database.
    func rows(_ sql: String, _ values: [String] = []) -> [[String?]]? {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return nil }
        defer { sqlite3_finalize(statement) }
        for (i, v) in values.enumerated() {
            sqlite3_bind_text(statement, Int32(i + 1), v, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        }
        var out: [[String?]] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                out.append((0..<sqlite3_column_count(statement)).map { i in
                    sqlite3_column_text(statement, i).map { String(cString: $0) }
                })
            case SQLITE_DONE: return out
            default: return nil
            }
        }
    }
}
