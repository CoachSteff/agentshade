import AppKit
import Carbon.HIToolbox

/// The keys that show and hide the overlay: a physical key and Carbon modifier flags.
/// No modifiers means no shortcut; it is stored that way so a cleared choice survives a restart.
struct Shortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32

    static let none = Shortcut(keyCode: 0, modifiers: 0)
    /// Control-Option-Command-A, wherever A sits on the current keyboard (on AZERTY it is where QWERTY has Q).
    static var standard: Shortcut {
        Shortcut(keyCode: KeyboardLayout.keyCode(for: "a") ?? UInt32(kVK_ANSI_A), modifiers: UInt32(controlKey | optionKey | cmdKey))
    }

    var isNone: Bool { modifiers == 0 }

    // MARK: Reading it

    /// The modifiers in the order macOS writes them, then the key: ⌃⌥⇧⌘A.
    func display(_ name: (UInt32) -> String? = KeyboardLayout.character) -> String {
        isNone ? "" : modifierSymbols + Self.keyName(keyCode, name)
    }

    var modifierSymbols: String {
        [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")]
            .filter { modifiers & UInt32($0.0) != 0 }.map(\.1).joined()
    }

    static let specialKeys: [Int: String] = [
        kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Delete: "⌫", kVK_Escape: "⎋", kVK_ForwardDelete: "⌦",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_DownArrow: "↓", kVK_UpArrow: "↑",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8",
        kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
        kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
    ]

    /// What the key is called: a named key, or the character it types in the layout, upper case.
    static func keyName(_ code: UInt32, _ name: (UInt32) -> String?) -> String {
        if let special = specialKeys[Int(code)] { return special }
        return name(code)?.uppercased() ?? "Key \(code)"
    }

    // MARK: Checking it

    enum Problem: Equatable {
        case needsModifier
        case reserved(String)    // what macOS uses it for
        case system              // a shortcut turned on in System Settings › Keyboard › Keyboard Shortcuts
        case taken               // another app holds it exclusively: the only clash with another app macOS reports
        case refused             // RegisterEventHotKey refused it for this app itself
    }

    /// Keys macOS or every app already answer to. Letters match by the character they type, the rest by position.
    private enum Key { case code(Int), char(String) }
    private static let reserved: [(Key, Int, String)] = [
        (.char("Q"), cmdKey, "Quit"), (.char("W"), cmdKey, "Close Window"), (.char("H"), cmdKey, "Hide"),
        (.char("M"), cmdKey, "Minimise"), (.char("C"), cmdKey, "Copy"), (.char("V"), cmdKey, "Paste"),
        (.char("X"), cmdKey, "Cut"), (.char("Z"), cmdKey, "Undo"), (.char("A"), cmdKey, "Select All"),
        (.char("S"), cmdKey, "Save"), (.char(","), cmdKey, "Settings"),
        (.char("H"), cmdKey | optionKey, "Hide Others"), (.char("Z"), cmdKey | shiftKey, "Redo"),
        (.char("Q"), cmdKey | shiftKey, "Log Out"), (.char("Q"), cmdKey | controlKey, "Lock Screen"),
        (.char("D"), cmdKey | optionKey, "Show or Hide the Dock"), (.char("F"), cmdKey | controlKey, "Full Screen"),
        (.code(kVK_Tab), cmdKey, "the app switcher"), (.code(kVK_Tab), cmdKey | shiftKey, "the app switcher"),
        (.code(kVK_ANSI_Grave), cmdKey, "switching windows"),
        (.code(kVK_Space), cmdKey, "Spotlight"), (.code(kVK_Space), controlKey, "switching input sources"),
        (.code(kVK_Space), controlKey | optionKey, "switching input sources"),
        (.code(kVK_Space), cmdKey | optionKey, "Finder search"), (.code(kVK_Space), cmdKey | controlKey, "Emoji & Symbols"),
        (.code(kVK_Escape), cmdKey | optionKey, "Force Quit"),
        (.code(kVK_ANSI_3), cmdKey | shiftKey, "screenshots"), (.code(kVK_ANSI_4), cmdKey | shiftKey, "screenshots"),
        (.code(kVK_ANSI_5), cmdKey | shiftKey, "screenshots"), (.code(kVK_ANSI_6), cmdKey | shiftKey, "screenshots"),
        (.code(kVK_ANSI_3), cmdKey | shiftKey | controlKey, "screenshots"), (.code(kVK_ANSI_4), cmdKey | shiftKey | controlKey, "screenshots"),
    ]

    /// Why it cannot be the shortcut, before asking macOS; nil when it may be tried.
    /// `system` lists the shortcuts turned on in System Settings, which RegisterEventHotKey does not refuse.
    func problem(_ name: (UInt32) -> String? = KeyboardLayout.character, system: [Shortcut] = []) -> Problem? {
        if isNone { return nil }
        if modifiers & UInt32(cmdKey | controlKey | optionKey) == 0 { return .needsModifier }
        let typed = Self.keyName(keyCode, name)
        for (key, mods, what) in Self.reserved where UInt32(mods) == modifiers {
            switch key {
            case .code(let c) where c == Int(keyCode): return .reserved(what)
            case .char(let ch) where ch == typed: return .reserved(what)
            default: continue
            }
        }
        return system.contains(self) ? .system : nil
    }

    /// Settings › Overlay says this, since a clash with another app's shortcut mostly goes unseen.
    static let clashHint = "macOS does not tell apps about most other apps' shortcuts: if the overlay does not respond, choose other keys."

    /// What Settings says when `self` could not replace `previous`.
    func warning(_ problem: Problem, previous: Shortcut, _ name: (UInt32) -> String? = KeyboardLayout.character) -> String {
        let keys = display(name)
        let keeping = previous.isNone ? "There is still no shortcut." : "\(previous.display(name)) stays the shortcut."
        switch problem {
        case .needsModifier: return "\(keys.isEmpty ? "A shortcut" : keys) needs ⌘, ⌃ or ⌥. \(keeping)"
        case .reserved(let what): return "macOS keeps \(keys) for \(what). \(keeping)"
        case .system: return "\(keys) is a macOS shortcut in System Settings › Keyboard › Keyboard Shortcuts. \(keeping)"
        case .taken: return "Another app already uses \(keys). \(keeping)"
        case .refused: return "macOS did not accept \(keys). \(keeping)"
        }
    }

    // MARK: Converting it

    init(keyCode: UInt32, modifiers: UInt32) { self.keyCode = keyCode; self.modifiers = modifiers }

    init(keyCode: UInt16, flags: NSEvent.ModifierFlags) {
        var m = 0
        if flags.contains(.command) { m |= cmdKey }
        if flags.contains(.option) { m |= optionKey }
        if flags.contains(.control) { m |= controlKey }
        if flags.contains(.shift) { m |= shiftKey }
        self.init(keyCode: UInt32(keyCode), modifiers: UInt32(m))
    }

    var modifierFlags: NSEvent.ModifierFlags {
        var f: NSEvent.ModifierFlags = []
        if modifiers & UInt32(cmdKey) != 0 { f.insert(.command) }
        if modifiers & UInt32(optionKey) != 0 { f.insert(.option) }
        if modifiers & UInt32(controlKey) != 0 { f.insert(.control) }
        if modifiers & UInt32(shiftKey) != 0 { f.insert(.shift) }
        return f
    }

    /// The key equivalent a menu item shows for it; empty when there is no shortcut.
    func menuKey(_ name: (UInt32) -> String? = KeyboardLayout.character) -> String {
        if isNone { return "" }
        let function: [Int: Int] = [
            kVK_LeftArrow: NSLeftArrowFunctionKey, kVK_RightArrow: NSRightArrowFunctionKey, kVK_DownArrow: NSDownArrowFunctionKey,
            kVK_UpArrow: NSUpArrowFunctionKey, kVK_ForwardDelete: NSDeleteFunctionKey, kVK_Home: NSHomeFunctionKey,
            kVK_End: NSEndFunctionKey, kVK_PageUp: NSPageUpFunctionKey, kVK_PageDown: NSPageDownFunctionKey,
            kVK_F1: NSF1FunctionKey, kVK_F2: NSF2FunctionKey, kVK_F3: NSF3FunctionKey, kVK_F4: NSF4FunctionKey,
            kVK_F5: NSF5FunctionKey, kVK_F6: NSF6FunctionKey, kVK_F7: NSF7FunctionKey, kVK_F8: NSF8FunctionKey,
            kVK_F9: NSF9FunctionKey, kVK_F10: NSF10FunctionKey, kVK_F11: NSF11FunctionKey, kVK_F12: NSF12FunctionKey,
            kVK_F13: NSF13FunctionKey, kVK_F14: NSF14FunctionKey, kVK_F15: NSF15FunctionKey, kVK_F16: NSF16FunctionKey,
            kVK_F17: NSF17FunctionKey, kVK_F18: NSF18FunctionKey, kVK_F19: NSF19FunctionKey, kVK_F20: NSF20FunctionKey,
        ]
        if let f = function[Int(keyCode)], let scalar = UnicodeScalar(f) { return String(Character(scalar)) }
        let plain: [Int: String] = [kVK_Return: "\r", kVK_Tab: "\t", kVK_Space: " ", kVK_Delete: "\u{8}", kVK_Escape: "\u{1b}"]
        if let p = plain[Int(keyCode)] { return p }
        return name(keyCode)?.lowercased() ?? ""
    }
}

/// The current keyboard layout, through Text Input Sources and UCKeyTranslate.
enum KeyboardLayout {
    /// The character a key types without modifiers, or nil for keys that type none.
    static func character(_ code: UInt32) -> String? {
        withLayout { layout in
            var dead: UInt32 = 0
            var length = 0
            var chars = [UniChar](repeating: 0, count: 4)
            let ok = UCKeyTranslate(layout, UInt16(code), UInt16(kUCKeyActionDown), 0, UInt32(LMGetKbdType()),
                                    OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &length, &chars)
            guard ok == noErr, length > 0 else { return nil }
            let s = String(utf16CodeUnits: chars, count: length)
            return s.unicodeScalars.allSatisfy({ $0.properties.isWhitespace || $0.value < 0x20 }) ? nil : s
        } ?? nil
    }

    /// The physical key that types `char` in the current keyboard layout.
    static func keyCode(for char: Character) -> UInt32? {
        (0..<128).first { character(UInt32($0)) == String(char) }.map(UInt32.init)
    }

    private static func withLayout<T>(_ body: (UnsafePointer<UCKeyboardLayout>) -> T) -> T? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(ptr).takeUnretainedValue() as Data
        return data.withUnsafeBytes { raw in
            raw.baseAddress.map { body($0.assumingMemoryBound(to: UCKeyboardLayout.self)) }
        }
    }
}

/// The keyboard shortcuts turned on in System Settings › Keyboard › Keyboard Shortcuts (Spotlight, screenshots, input sources…).
enum SystemShortcuts {
    static func enabled() -> [Shortcut] {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr, let all = list?.takeRetainedValue() as? [[String: Any]] else { return [] }
        let mask = UInt32(cmdKey | shiftKey | optionKey | controlKey)
        return all.compactMap { entry in
            guard (entry[kHISymbolicHotKeyEnabled] as? Bool) == true,
                  let code = (entry[kHISymbolicHotKeyCode] as? NSNumber)?.uint32Value,
                  let mods = (entry[kHISymbolicHotKeyModifiers] as? NSNumber)?.uint32Value, mods & mask != 0 else { return nil }
            return Shortcut(keyCode: code, modifiers: mods & mask)
        }
    }
}

/// Something that can hold one system-wide shortcut; tests stand in a registrar that refuses.
protocol HotKeyRegistrar: AnyObject {
    /// Registers the shortcut; noErr when it is registered. macOS refuses it when this process holds it already, or when
    /// `exclusive` is asked and another process holds it exclusively. A plain registration beside another app's always succeeds.
    func register(_ shortcut: Shortcut, exclusive: Bool) -> OSStatus
    func unregister()
}

/// Holds the shortcut that shows and hides the overlay: a new one replaces the old only once macOS accepts it.
final class ShortcutController {
    let registrar: HotKeyRegistrar
    private let name: (UInt32) -> String?
    private let system: () -> [Shortcut]
    /// The shortcut that works right now; `.none` when there is none.
    private(set) var active = Shortcut.none

    init(registrar: HotKeyRegistrar, name: @escaping (UInt32) -> String? = KeyboardLayout.character,
         system: @escaping () -> [Shortcut] = SystemShortcuts.enabled) {
        self.registrar = registrar
        self.name = name
        self.system = system
    }

    /// At launch: registers the saved shortcut; the warning says why it does not work.
    func start(_ shortcut: Shortcut) -> String? {
        active = .none
        guard let warning = change(to: shortcut) else { return nil }
        switch lastProblem {
        case .taken: return "Another app already uses \(shortcut.display(name)), so it does nothing here. Choose other keys."
        case .refused: return "macOS did not accept \(shortcut.display(name)), so it does nothing here. Choose other keys."
        default: return warning
        }
    }

    private var lastProblem: Shortcut.Problem?

    /// Tries `shortcut`; nil when it is now active, or a warning while the previous one stays active.
    func change(to shortcut: Shortcut) -> String? {
        if shortcut == active { return nil }
        if shortcut.isNone {
            registrar.unregister()
            active = .none
            return nil
        }
        lastProblem = shortcut.problem(name, system: system())
        if let problem = lastProblem { return shortcut.warning(problem, previous: active, name) }
        registrar.unregister()
        lastProblem = claim(shortcut)
        guard let problem = lastProblem else {
            active = shortcut
            return nil
        }
        if !active.isNone, registrar.register(active, exclusive: false) != noErr { active = .none }
        return shortcut.warning(problem, previous: active, name)
    }

    /// Registers `shortcut`, shared like other apps' shortcuts; nil when it now works, otherwise why not.
    /// An exclusive try first is the one way macOS reports another app: it refuses only while another app holds the keys
    /// exclusively, and then a plain registration would succeed but never get a press. A plain holder cannot be seen.
    private func claim(_ shortcut: Shortcut) -> Shortcut.Problem? {
        if registrar.register(shortcut, exclusive: true) == noErr {
            registrar.unregister()
            return registrar.register(shortcut, exclusive: false) == noErr ? nil : .refused
        }
        guard registrar.register(shortcut, exclusive: false) == noErr else { return .refused }   // this app holds it
        registrar.unregister()
        return .taken
    }

    /// While Settings records a new shortcut, the current one must not fire.
    func suspend() { if !active.isNone { registrar.unregister() } }
    func resume() { if !active.isNone, registrar.register(active, exclusive: false) != noErr { active = .none } }
}
