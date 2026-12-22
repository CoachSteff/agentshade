import AppKit

/// The menu behind ⌘C, ⌘V and the like in Settings. macOS sends those keys to the app's main menu, also when it never
/// shows it: Agentshade has no Dock icon, so the menu bar stays with the app you were in.
final class MainMenu: NSMenu {
    /// True while the overlay has the keys. Then no key reaches this menu: ⌘Q there must not quit, nor ⌘V change
    /// a field in a Settings window behind it. The overlay handles its own ⌘C.
    var overlayHasKeys: () -> Bool = { NSApp.keyWindow is OverlayWindow }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        overlayHasKeys() ? false : super.performKeyEquivalent(with: event)
    }

    static func make() -> MainMenu {
        let main = MainMenu()
        func submenu(_ title: String, _ items: [NSMenuItem]) {
            let menu = NSMenu(title: title)
            menu.items = items
            main.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = menu
        }
        func item(_ title: String, _ action: Selector, _ key: String) -> NSMenuItem { NSMenuItem(title: title, action: action, keyEquivalent: key) }

        // No targets: each goes to whatever has the keys, such as the text field you are typing in.
        submenu("Agentshade", [item("Quit Agentshade", #selector(NSApplication.terminate(_:)), "q")])
        submenu("File", [item("Close Window", #selector(NSWindow.performClose(_:)), "w")])
        submenu("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "Z"),
            .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"),
            item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ])
        return main
    }
}
