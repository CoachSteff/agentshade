import Foundation
import Observation

/// Which harnesses Settings › Agents lists: the first seven always, the others once their data folder is on this Mac.
/// It only looks at folders; which harnesses are turned off stays in `ShadeSettings.disabledHarnesses`.
@MainActor @Observable
final class HarnessList {
    private(set) var listed: [Harness]
    /// What the last check found, for the line under the button.
    private(set) var result: String?
    private let root: URL

    init(root: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.root = root
        listed = Self.present(under: root)
    }

    /// Looks again, now. Every harness appears once, in `Harness.allCases` order.
    func check() {
        let found = Self.present(under: root)
        let new = found.filter { !listed.contains($0) }
        listed = found
        result = new.isEmpty ? "No new harnesses found." : "Found \(new.map(\.name).formatted(.list(type: .and).locale(Locale(identifier: "en_GB"))))."
    }

    nonisolated static func present(under root: URL) -> [Harness] {
        Harness.allCases.filter { h in
            h.dataFolders.isEmpty || h.dataFolders.contains {
                var isFolder: ObjCBool = false
                return FileManager.default.fileExists(atPath: root.appendingPathComponent($0).path, isDirectory: &isFolder) && isFolder.boolValue
            }
        }
    }
}

extension Harness {
    /// Folders in the home folder of which one shows the harness is on this Mac; empty for the harnesses that are always listed.
    /// `~/.cursor` alone does not count: other tools create it to register their MCP servers.
    var dataFolders: [String] {
        switch self {
        case .claudeCode, .codex, .craftAgents, .antigravity, .geminiCLI, .yab, .agentSDK: []
        case .cursor: [".cursor/chats", ".cursor/projects"]
        case .opencode: [".local/share/opencode"]
        case .mistralVibe: [".vibe"]
        case .aider: [".aider"]
        }
    }
}
