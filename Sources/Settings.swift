import Foundation
import Observation
import SwiftUI

enum Backdrop: String, Codable, CaseIterable, Identifiable {
    case space, frosted
    var id: String { rawValue }
    var label: String { self == .space ? "Deep space" : "Frosted glass" }
}

enum WhenDone: String, Codable, CaseIterable, Identifiable {
    case keep, hide
    var id: String { rawValue }
    var label: String { self == .keep ? "Keep showing, marked done" : "Fade out" }
}

enum FrameRate: Int, Codable, CaseIterable, Identifiable {
    case fps30 = 30, fps60 = 60
    var id: Int { rawValue }
    var label: String { "\(rawValue) fps" }
}

struct ShadeSettings: Codable, Equatable {
    // When the overlay appears
    var showWhenIdle = true
    var awayDelay: Double = 120
    var showWhenAgentStarts = false
    var quietAfterDismiss = false
    var whenDone = WhenDone.keep
    var everyDisplay = true
    var hotKey = true

    // How it looks
    var backdrop = Backdrop.space
    var veil = 0.9
    var rotation = 1.0
    var glow = 1.0
    var particles = 1.0
    var grain = 0.35
    var showLabels = true
    var showActivity = true
    var showClock = true
    var showLegend = true
    var vaultStars = true
    var vaultPath: String? = nil
    var frameRate = FrameRate.fps30

    // Detection
    var silence: Double = 120
    var disabledHarnesses: [Harness] = []
    var demo = false

    // General
    var showMenuIcon = true

    private static let key = "settings.v1"

    /// Stored keys are laid over the defaults, so settings saved by an older version keep working.
    static func load() -> ShadeSettings {
        guard let stored = UserDefaults.standard.data(forKey: key),
              let storedDict = try? JSONSerialization.jsonObject(with: stored) as? [String: Any],
              let defaults = try? JSONEncoder().encode(ShadeSettings()),
              var dict = try? JSONSerialization.jsonObject(with: defaults) as? [String: Any] else { return ShadeSettings() }
        dict.merge(storedDict) { _, new in new }
        guard let merged = try? JSONSerialization.data(withJSONObject: dict),
              let s = try? JSONDecoder().decode(ShadeSettings.self, from: merged) else { return ShadeSettings() }
        return s
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: Self.key) }
    }
}

@MainActor @Observable
final class ShadeState {
    var settings = ShadeSettings.load() {
        didSet {
            guard settings != oldValue else { return }
            if persist { settings.save() }
            onSettingsChange?()
        }
    }
    var persist = true
    /// Set while the overlay is up; the scene plays its opening from this moment.
    var shownAt: Date?
    var onSettingsChange: (() -> Void)?
    /// Pause from the menu: no automatic overlay until this moment.
    var pausedUntil: Date?
    /// Set when you dismiss the overlay while agents are still busy; it stays away until they finish.
    var dismissedDuringWork = false
}

// MARK: - Colour helpers

struct RGB: Equatable {
    var r: Double, g: Double, b: Double

    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }
    init(hex: String) {
        let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0xFFFFFF
        self.init(Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }

    func color(_ alpha: Double = 1) -> Color { Color(.sRGB, red: r, green: g, blue: b, opacity: alpha) }
    func mix(_ o: RGB, _ t: Double) -> RGB { RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t) }

    static let white = RGB(1, 1, 1)
    static func average(_ list: [RGB]) -> RGB? {
        guard !list.isEmpty else { return nil }
        let n = Double(list.count)
        return RGB(list.map(\.r).reduce(0, +) / n, list.map(\.g).reduce(0, +) / n, list.map(\.b).reduce(0, +) / n)
    }
}

extension Color {
    init(hex: String) { self = RGB(hex: hex).color() }
    static let shade = Color(hex: "7C6CFF")
    static let shadeCyan = Color(hex: "54D2FF")
}

extension ModelFamily {
    var rgb: RGB { RGB(hex: hex) }
}
