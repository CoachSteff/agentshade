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

enum NotifyMode: String, Codable, CaseIterable, Identifiable {
    case off, each, all
    var id: String { rawValue }
    var label: String {
        switch self {
        case .off: "Off"
        case .each: "Each session"
        case .all: "When all are done"
        }
    }
}

enum TextStyle: String, Codable, CaseIterable, Identifiable {
    case readable, braille, runes, ogham, font
    var id: String { rawValue }
    var label: String {
        switch self {
        case .readable: "Readable"
        case .braille: "Braille"
        case .runes: "Runes"
        case .ogham: "Ogham"
        case .font: "Installed font"
        }
    }
    /// How a style writes the given words (an installed font draws them itself).
    func write(_ text: String) -> String {
        switch self {
        case .readable, .font: text
        case .braille: text.braille
        case .runes: text.transliterated(Self.runeTable, space: " ", dot: "\u{16EB}")
        case .ogham: text.transliterated(Self.oghamTable, space: "\u{1680}", dot: "\u{1680}")
        }
    }

    // Elder Futhark, letter for letter. Apple Symbols has the glyphs on every Mac.
    static let runeTable: [Character: String] = [
        "a": "ᚨ", "b": "ᛒ", "c": "ᚲ", "d": "ᛞ", "e": "ᛖ", "f": "ᚠ", "g": "ᚷ", "h": "ᚺ", "i": "ᛁ", "j": "ᛃ", "k": "ᚲ", "l": "ᛚ", "m": "ᛗ",
        "n": "ᚾ", "o": "ᛟ", "p": "ᛈ", "q": "ᚲ", "r": "ᚱ", "s": "ᛊ", "t": "ᛏ", "u": "ᚢ", "v": "ᚹ", "w": "ᚹ", "x": "ᚲᛊ", "y": "ᛃ", "z": "ᛉ",
    ]
    // Ogham, the old Irish stroke alphabet.
    static let oghamTable: [Character: String] = [
        "a": "ᚐ", "b": "ᚁ", "c": "ᚉ", "d": "ᚇ", "e": "ᚓ", "f": "ᚃ", "g": "ᚌ", "h": "ᚆ", "i": "ᚔ", "j": "ᚔ", "k": "ᚉ", "l": "ᚂ", "m": "ᚋ",
        "n": "ᚅ", "o": "ᚑ", "p": "ᚚ", "q": "ᚊ", "r": "ᚏ", "s": "ᚄ", "t": "ᚈ", "u": "ᚒ", "v": "ᚃ", "w": "ᚃ", "x": "ᚉᚄ", "y": "ᚔ", "z": "ᚎ",
    ]
}

extension String {
    /// Letters through a table; digits go through it as a-j, so counts hide too.
    func transliterated(_ table: [Character: String], space: String, dot: String) -> String {
        let digits: [Character: Character] = ["1": "a", "2": "b", "3": "c", "4": "d", "5": "e", "6": "f", "7": "g", "8": "h", "9": "i", "0": "j"]
        var out = ""
        for ch in lowercased() {
            if let v = table[digits[ch] ?? ch] { out += v }
            else if ch == " " { out += space }
            else if ch == "\n" { out.append(ch) }
            else if ch == "·" || ch == "." || ch == ":" || ch == "-" { out += dot }
        }
        return out
    }

    /// Grade 1 Braille, letter by letter: the overlay keeps its look while names stay unreadable at a glance.
    var braille: String {
        let letters: [Character: UInt32] = [
            "a": 0x01, "b": 0x03, "c": 0x09, "d": 0x19, "e": 0x11, "f": 0x0B, "g": 0x1B, "h": 0x13, "i": 0x0A, "j": 0x1A,
            "k": 0x05, "l": 0x07, "m": 0x0D, "n": 0x1D, "o": 0x15, "p": 0x0F, "q": 0x1F, "r": 0x17, "s": 0x0E, "t": 0x1E,
            "u": 0x25, "v": 0x27, "w": 0x3A, "x": 0x2D, "y": 0x3D, "z": 0x35,
        ]
        let digits: [Character: Character] = ["1": "a", "2": "b", "3": "c", "4": "d", "5": "e", "6": "f", "7": "g", "8": "h", "9": "i", "0": "j"]
        var out = ""
        var inNumber = false
        for ch in lowercased() {
            if let d = digits[ch] {
                if !inNumber { out.unicodeScalars.append(UnicodeScalar(0x2800 + 0x3C)!) }   // number sign
                inNumber = true
                out.unicodeScalars.append(UnicodeScalar(0x2800 + letters[d]!)!)
                continue
            }
            inNumber = false
            if let v = letters[ch] { out.unicodeScalars.append(UnicodeScalar(0x2800 + v)!) }
            else if ch == "." || ch == ":" { out.unicodeScalars.append(UnicodeScalar(0x2800 + 0x32)!) }
            else if ch == "-" || ch == "·" { out.unicodeScalars.append(UnicodeScalar(0x2800 + 0x24)!) }
            else if ch == " " || ch == "\n" { out.append(ch) }
            else { out.unicodeScalars.append(UnicodeScalar(0x2800)!) }
        }
        return out
    }
}

enum Interaction: String, Codable, CaseIterable, Identifiable {
    case explore, leave
    var id: String { rawValue }
    var label: String { self == .explore ? "Explore it (Esc returns)" : "Return to work at once" }
}

/// Where Explore keeps its "Return to work" button.
enum ReturnCorner: String, Codable, CaseIterable, Identifiable {
    case topLeft, topRight, bottomLeft, bottomRight
    var id: String { rawValue }
    var label: String {
        switch self {
        case .topLeft: "Top left"
        case .topRight: "Top right"
        case .bottomLeft: "Bottom left"
        case .bottomRight: "Bottom right"
        }
    }
    /// The name `--return-corner` takes, such as "top-left".
    var argument: String { label.lowercased().replacingOccurrences(of: " ", with: "-") }
    init?(argument: String) {
        guard let corner = Self.allCases.first(where: { $0.argument == argument }) else { return nil }
        self = corner
    }
    var alignment: Alignment {
        switch self {
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }

    /// The button's distance from the side and from the top or bottom of the screen, the same in every corner.
    static let sideMargin = 40.0, edgeMargin = 34.0
    /// The strip along that edge that the button needs for itself: its margin, its height (just under 32) and a gap.
    static let strip = edgeMargin + 32 + 12

    /// Where the top of the detail panel goes: centred on the right, moved only as far as it takes to clear a button on that side.
    func panelTop(height: Double, screen: Double) -> Double {
        let centred = (screen - height) / 2
        return switch self {
        case .topRight: max(centred, Self.strip)
        case .bottomRight: min(centred, screen - Self.strip - height)
        case .topLeft, .bottomLeft: centred
        }
    }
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
    /// Only work that has gone on this long brings the overlay up (0 = any work).
    var minWork: Double = 0

    // Quiet times: the overlay never appears by itself
    var quietMeetings = false
    var quietCalls = false { didSet { quietCallsChosen = true } }   // opt-in (Steff, 23 Dec 2026)
    /// Whether you ever switched the call check yourself. Up to 1.9.1 it was on by default and stored with every save.
    private(set) var quietCallsChosen = false
    var quietDisplayAwake = true
    var quietHours = false
    var quietFrom = 22 * 60
    var quietTo = 7 * 60

    // Notifications
    var notify = NotifyMode.all
    var chime = true
    var notifyOnlyAway = true
    var whenDone = WhenDone.keep
    var everyDisplay = true
    var interaction = Interaction.explore
    var returnCorner = ReturnCorner.topRight
    /// Shows and hides the overlay from anywhere; `.none` when cleared.
    var shortcut = Shortcut.standard

    // How it looks
    var theme = ThemeID.space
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
    var textStyle = TextStyle.readable
    var scriptFont = ""
    var vaultStars = true
    var vaultPath: String? = nil
    var frameRate = FrameRate.fps30

    // Detection
    var silence: Double = 120
    var disabledHarnesses: [Harness] = []
    /// The harnesses you added yourself.
    var customHarnesses: [CustomHarness] = []
    var demo = false

    // General
    var showMenuIcon = true
    var checkForUpdates = false      // opt-in (Steff, 21 Dec 2026); once a day, asks GitHub for the latest release; a notice only

    private static let key = "settings.v1"

    /// Stored keys are laid over the defaults, so settings saved by an older version keep working.
    static func load() -> ShadeSettings {
        UserDefaults.standard.data(forKey: key).map(decoded(from:)) ?? ShadeSettings()
    }

    /// Saved settings laid over the defaults; anything unreadable gives the defaults.
    static func decoded(from stored: Data) -> ShadeSettings {
        guard let storedDict = try? JSONSerialization.jsonObject(with: stored) as? [String: Any],
              let defaults = try? JSONEncoder().encode(ShadeSettings()),
              var dict = try? JSONSerialization.jsonObject(with: defaults) as? [String: Any] else { return ShadeSettings() }
        dict.merge(storedDict) { _, new in new }
        // Before 1.6 the shortcut was fixed and could only be turned off.
        if storedDict["shortcut"] == nil, storedDict["hotKey"] as? Bool == false {
            dict["shortcut"] = ["keyCode": 0, "modifiers": 0]
        }
        // A call check stored without a choice is the old default, not a wish.
        if storedDict["quietCallsChosen"] as? Bool != true { dict["quietCalls"] = false }
        // One harness of your own this version cannot read (a format from a newer one) must not cost you every setting.
        if let own = storedDict["customHarnesses"] as? [Any] {
            dict["customHarnesses"] = own.filter {
                guard let entry = $0 as? [String: Any], let data = try? JSONSerialization.data(withJSONObject: entry) else { return false }
                return (try? JSONDecoder().decode(CustomHarness.self, from: data)) != nil
            }
        }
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
    /// Settings asks for a new shortcut here; the app saves it only when macOS accepts it.
    var requestShortcut: ((Shortcut) -> Void)?
    /// Settings records keys: the current shortcut must not fire meanwhile.
    var recordingShortcut: ((Bool) -> Void)?
    /// Why the last shortcut asked for is not the one that works; nil when all is well.
    var shortcutWarning: String?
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
