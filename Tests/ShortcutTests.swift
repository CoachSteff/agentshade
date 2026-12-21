import AppKit
import Carbon.HIToolbox
import Foundation

/// Stands in for Carbon as measured in docs/shortcut-clash.md: `refuse` is held by this process (every registration
/// refused), `elsewhere` by another app exclusively (only an exclusive registration refused).
private final class FakeRegistrar: HotKeyRegistrar {
    var refuse: [Shortcut] = []
    var elsewhere: [Shortcut] = []
    var held: Shortcut?
    var heldExclusively = false
    var log: [String] = []
    func register(_ shortcut: Shortcut, exclusive: Bool) -> OSStatus {
        log.append("register \(shortcut.keyCode)/\(shortcut.modifiers)\(exclusive ? " exclusive" : "")")
        if refuse.contains(shortcut) || (exclusive && elsewhere.contains(shortcut)) { return OSStatus(eventHotKeyExistsErr) }
        held = shortcut
        heldExclusively = exclusive
        return noErr
    }
    func unregister() { log.append("unregister"); held = nil }
}

/// A QWERTY layout, so the tests read the same on any keyboard.
private func qwerty(_ code: UInt32) -> String? {
    let keys: [Int: String] = [kVK_ANSI_A: "a", kVK_ANSI_K: "k", kVK_ANSI_Q: "q", kVK_ANSI_W: "w", kVK_ANSI_C: "c",
                               kVK_ANSI_D: "d", kVK_ANSI_L: "l", kVK_ANSI_3: "3", kVK_ANSI_4: "4", kVK_ANSI_5: "5", kVK_ANSI_Grave: "`"]
    return keys[Int(code)]
}

/// AZERTY: the key where QWERTY has Q types A, and the one where it has A types Q.
private func azerty(_ code: UInt32) -> String? {
    switch Int(code) { case kVK_ANSI_Q: "a"; case kVK_ANSI_A: "q"; case kVK_ANSI_3: "\""; default: qwerty(code) }
}

func shortcutTests() {
    let cok = UInt32(controlKey | optionKey | cmdKey)
    let a = Shortcut(keyCode: UInt32(kVK_ANSI_A), modifiers: cok)
    let k = Shortcut(keyCode: UInt32(kVK_ANSI_K), modifiers: cok)

    // Defaulting.
    check(ShadeSettings().shortcut == .standard, "the default shortcut is the standard one")
    check(Shortcut.standard.modifiers == cok, "the standard shortcut is ⌃⌥⌘")
    check(Shortcut.standard.display() == "⌃⌥⌘A", "the standard shortcut reads ⌃⌥⌘A on this keyboard, got \(Shortcut.standard.display())")
    check(ShadeSettings.decoded(from: Data("{}".utf8)).shortcut == .standard, "settings without a shortcut get the default")
    check(ShadeSettings.decoded(from: Data(#"{"hotKey": true}"#.utf8)).shortcut == .standard, "an old setting with the shortcut on keeps the default")
    check(ShadeSettings.decoded(from: Data(#"{"hotKey": false}"#.utf8)).shortcut.isNone, "an old setting with the shortcut off becomes no shortcut")

    // Storing.
    var s = ShadeSettings()
    s.shortcut = k
    let stored = try! JSONEncoder().encode(s)
    check(ShadeSettings.decoded(from: stored).shortcut == k, "a chosen shortcut survives saving and loading")
    check(ShadeSettings.decoded(from: Data(#"{"shortcut": {"keyCode": 40, "modifiers": 4352}}"#.utf8)).shortcut
          == Shortcut(keyCode: 40, modifiers: UInt32(cmdKey | controlKey)), "a stored shortcut is read back")
    check(ShadeSettings.decoded(from: Data(#"{"shortcut": "nonsense"}"#.utf8)) == ShadeSettings(), "an unreadable shortcut gives the defaults")

    // Clearing.
    s.shortcut = .none
    let cleared = ShadeSettings.decoded(from: try! JSONEncoder().encode(s))
    check(cleared.shortcut.isNone, "a cleared shortcut stays cleared after a restart")
    check(Shortcut.none.display().isEmpty && Shortcut.none.menuKey().isEmpty && Shortcut.none.modifierFlags.isEmpty,
          "no shortcut gives the menu item no key equivalent")

    // Display strings.
    check(a.display(qwerty) == "⌃⌥⌘A", "⌃⌥⌘A reads in macOS order")
    check(Shortcut(keyCode: UInt32(kVK_ANSI_K), modifiers: UInt32(cmdKey | shiftKey | optionKey | controlKey)).display(qwerty) == "⌃⌥⇧⌘K",
          "all four modifiers read ⌃⌥⇧⌘")
    check(Shortcut(keyCode: UInt32(kVK_F5), modifiers: UInt32(optionKey)).display(qwerty) == "⌥F5", "function keys are named")
    check(Shortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | optionKey)).display(qwerty) == "⌃⌥Space", "Space is named")
    check(Shortcut(keyCode: UInt32(kVK_UpArrow), modifiers: UInt32(cmdKey | optionKey)).display(qwerty) == "⌥⌘↑", "arrows are drawn")
    check(Shortcut(keyCode: UInt32(kVK_ANSI_Q), modifiers: cok).display(azerty) == "⌃⌥⌘A", "on AZERTY the key that types A reads A")
    check(a.menuKey(qwerty) == "a" && a.modifierFlags == [.control, .option, .command], "the menu item shows the chosen keys")
    check(Shortcut(keyCode: UInt32(kVK_F5), modifiers: UInt32(optionKey)).menuKey(qwerty) == String(Character(UnicodeScalar(NSF5FunctionKey)!)),
          "a function key becomes the menu's function key")
    check(Shortcut(keyCode: UInt16(kVK_ANSI_K), flags: [.command, .shift]) == Shortcut(keyCode: UInt32(kVK_ANSI_K), modifiers: UInt32(cmdKey | shiftKey)),
          "event flags convert to Carbon flags")
    check(Shortcut(keyCode: 7, modifiers: cok).modifierFlags == [.control, .option, .command], "Carbon flags convert back")

    // Validation and reserved shortcuts.
    check(a.problem(qwerty) == nil && k.problem(qwerty) == nil, "⌃⌥⌘A and ⌃⌥⌘K may be tried")
    check(Shortcut(keyCode: UInt32(kVK_ANSI_K), modifiers: 0).isNone, "a key without modifiers is no shortcut")
    check(Shortcut(keyCode: UInt32(kVK_ANSI_K), modifiers: UInt32(shiftKey)).problem(qwerty) == .needsModifier, "⇧K alone is refused")
    check(Shortcut(keyCode: UInt32(kVK_F5), modifiers: UInt32(shiftKey)).problem(qwerty) == .needsModifier, "⇧F5 alone is refused")
    let reservedOnes: [(Int, Int, String)] = [
        (kVK_ANSI_Q, cmdKey, "⌘Q"), (kVK_Tab, cmdKey, "⌘Tab"), (kVK_Space, cmdKey, "⌘Space"), (kVK_Space, controlKey, "⌃Space"),
        (kVK_ANSI_3, cmdKey | shiftKey, "⌘⇧3"), (kVK_ANSI_4, cmdKey | shiftKey, "⌘⇧4"), (kVK_ANSI_5, cmdKey | shiftKey, "⌘⇧5"),
        (kVK_Escape, cmdKey | optionKey, "⌥⌘Esc"), (kVK_ANSI_Grave, cmdKey, "⌘`"),
    ]
    for (code, mods, name) in reservedOnes {
        if case .reserved = Shortcut(keyCode: UInt32(code), modifiers: UInt32(mods)).problem(qwerty) {} else { check(false, "\(name) is reserved") ; continue }
        check(true, "\(name) is reserved")
    }
    check(Shortcut(keyCode: UInt32(kVK_ANSI_Q), modifiers: UInt32(cmdKey | optionKey)).problem(qwerty) == nil, "⌥⌘Q is not reserved")
    check(Shortcut(keyCode: UInt32(kVK_ANSI_A), modifiers: UInt32(cmdKey)).problem(azerty) == .reserved("Quit"),
          "on AZERTY ⌘ with the key that types Q is Quit")
    check(Shortcut(keyCode: UInt32(kVK_ANSI_3), modifiers: UInt32(cmdKey | shiftKey)).problem(azerty) == .reserved("screenshots"),
          "screenshot keys are reserved by position, whatever the layout types")
    let quit = Shortcut(keyCode: UInt32(kVK_ANSI_Q), modifiers: UInt32(cmdKey))
    check(quit.warning(.reserved("Quit"), previous: a, qwerty) == "macOS keeps ⌘Q for Quit. ⌃⌥⌘A stays the shortcut.", "the reserved warning names the keys")

    // Registering: success, clearing, refusal.
    let fake = FakeRegistrar()
    let controller = ShortcutController(registrar: fake, name: qwerty, system: { [Shortcut(keyCode: UInt32(kVK_ANSI_L), modifiers: UInt32(controlKey | cmdKey))] })
    check(controller.start(a) == nil && controller.active == a && fake.held == a, "the saved shortcut is registered at launch")
    check(controller.change(to: k) == nil && controller.active == k && fake.held == k, "a new shortcut replaces the old one at once")
    check(fake.log.suffix(4) == ["unregister", "register \(k.keyCode)/\(k.modifiers) exclusive", "unregister", "register \(k.keyCode)/\(k.modifiers)"],
          "the old shortcut is unregistered first; the new one is tried exclusively, then held shared")
    check(!fake.heldExclusively, "a working shortcut is shared like other apps' shortcuts, never kept exclusively")
    check(controller.change(to: .none) == nil && controller.active.isNone && fake.held == nil, "clearing unregisters the shortcut")
    _ = controller.change(to: a)

    fake.elsewhere = [k]
    let warning = controller.change(to: k)
    check(warning == "Another app already uses ⌃⌥⌘K. ⌃⌥⌘A stays the shortcut.", "keys another app holds exclusively give a warning naming them, got \(warning ?? "nil")")
    check(controller.active == a && fake.held == a && !fake.heldExclusively, "after a clash the previous shortcut is registered again, shared")
    fake.elsewhere = []

    fake.refuse = [k]
    let refused = controller.change(to: k)
    check(refused == "macOS did not accept ⌃⌥⌘K. ⌃⌥⌘A stays the shortcut.", "a refusal for this app itself does not blame another app, got \(refused ?? "nil")")
    check(controller.active == a && fake.held == a, "after a refusal the previous shortcut is registered again")
    fake.refuse = []
    check(Shortcut.clashHint == "macOS does not tell apps about most other apps' shortcuts: if the overlay does not respond, choose other keys.",
          "Settings says a clash with another app mostly goes unseen")
    check(!Shortcut.clashHint.contains("Another app already uses"), "the hint claims no clash")

    let emoji = Shortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | cmdKey | optionKey))
    check(emoji.problem(qwerty, system: [emoji]) == .system, "a shortcut turned on in System Settings is reserved")
    check(emoji.problem(qwerty, system: []) == nil, "the same keys are free when System Settings does not use them")
    let picker = Shortcut(keyCode: UInt32(kVK_ANSI_L), modifiers: UInt32(controlKey | cmdKey))
    check(controller.change(to: picker) == "⌃⌘L is a macOS shortcut in System Settings › Keyboard › Keyboard Shortcuts. ⌃⌥⌘A stays the shortcut.",
          "the controller warns about a System Settings shortcut")
    check(SystemShortcuts.enabled().allSatisfy { !$0.isNone }, "System Settings shortcuts are read with their modifiers")

    let before = fake.log.count
    check(controller.change(to: quit)?.hasPrefix("macOS keeps ⌘Q") == true, "a reserved shortcut gives a warning")
    check(fake.log.count == before && controller.active == a, "a reserved shortcut is never registered and the previous one stays")
    check(controller.change(to: Shortcut(keyCode: UInt32(kVK_ANSI_K), modifiers: UInt32(shiftKey))) == "⇧K needs ⌘, ⌃ or ⌥. ⌃⌥⌘A stays the shortcut.",
          "a shortcut without ⌘, ⌃ or ⌥ gives a warning")

    let lone = FakeRegistrar()
    lone.elsewhere = [a]
    let fresh = ShortcutController(registrar: lone, name: qwerty, system: { [] })
    check(fresh.start(a) == "Another app already uses ⌃⌥⌘A, so it does nothing here. Choose other keys." && fresh.active.isNone && lone.held == nil,
          "a saved shortcut another app holds exclusively warns at launch and nothing is active")
    let selfRefused = FakeRegistrar()
    selfRefused.refuse = [a]
    check(ShortcutController(registrar: selfRefused, name: qwerty, system: { [] }).start(a) == "macOS did not accept ⌃⌥⌘A, so it does nothing here. Choose other keys.",
          "a saved shortcut refused for this app itself says macOS refused it at launch")
    check(fresh.change(to: k) == nil && fresh.active == k, "another shortcut can then be chosen")

    // Recording suspends the shortcut and puts it back.
    controller.suspend()
    check(fake.held == nil, "the shortcut does not fire while new keys are recorded")
    controller.resume()
    check(fake.held == a, "the shortcut works again after recording")

    // The snapshot aid goes through the same path.
    check(SimulatedClash.warning(keeping: .standard)?.hasPrefix("Another app already uses ⌃⌥⌘") == true, "the simulated clash shows a warning")
    let simulated = SimulatedClash(refusing: k)
    check(simulated.register(k, exclusive: true) != noErr && simulated.register(k, exclusive: false) == noErr,
          "the simulated clash behaves like an app holding the keys exclusively")
}
