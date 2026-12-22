import AppKit

/// ⌘C, ⌘V and the like in Settings go through a menu you never see; on the overlay they must not (B-051).
@MainActor func mainMenuTests() {
    let menu = MainMenu.make()
    let items = menu.items.flatMap { $0.submenu?.items ?? [] }.filter { !$0.isSeparatorItem }
    let keys = Dictionary(uniqueKeysWithValues: items.map { ($0.keyEquivalent, $0.action.map(NSStringFromSelector) ?? "") })
    check(keys == ["q": "terminate:", "w": "performClose:", "z": "undo:", "Z": "redo:", "x": "cut:", "c": "copy:", "v": "paste:", "a": "selectAll:"],
          "every key does the standard thing, got \(keys)")
    check(items.allSatisfy { $0.keyEquivalentModifierMask == .command && $0.target == nil }, "all with ⌘, all to whatever has the keys")

    // A stand-in item counts, so the tests never quit, close or paste.
    let counter = PressCounter()
    let own = NSMenuItem(title: "Count", action: #selector(PressCounter.press), keyEquivalent: "j")
    own.target = counter
    menu.items[0].submenu?.addItem(own)
    let press = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: 0,
                                 context: nil, characters: "j", charactersIgnoringModifiers: "j", isARepeat: false, keyCode: 38)!
    menu.overlayHasKeys = { true }
    check(!menu.performKeyEquivalent(with: press) && counter.presses == 0, "no key on the overlay reaches the menu")
    menu.overlayHasKeys = { false }
    check(menu.performKeyEquivalent(with: press) && counter.presses == 1, "in Settings it does")
}

private final class PressCounter: NSObject {
    var presses = 0
    @objc func press() { presses += 1 }
}
