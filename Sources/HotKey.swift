import Carbon.HIToolbox

/// A system-wide shortcut through Carbon's hot key API, which needs no Accessibility permission.
final class HotKey: HotKeyRegistrar {
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, data in
            guard let data else { return noErr }
            Unmanaged<HotKey>.fromOpaque(data).takeUnretainedValue().action()
            return noErr
        }, 1, &spec, me, &handler)
    }

    /// noErr when the shortcut is registered; see `HotKeyRegistrar` for when macOS refuses.
    func register(_ shortcut: Shortcut, exclusive: Bool) -> OSStatus {
        unregister()
        let id = EventHotKeyID(signature: OSType(0x4147_5348), id: 1) // "AGSH"
        let options = exclusive ? OptionBits(kEventHotKeyExclusive) : 0
        let status = RegisterEventHotKey(shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(), options, &ref)
        if status != noErr { ref = nil }
        return status
    }

    func unregister() {
        if let ref { UnregisterEventHotKey(ref) }
        ref = nil
    }

    /// The physical key that types `char` in the current keyboard layout.
    static func keyCode(for char: Character) -> UInt32? { KeyboardLayout.keyCode(for: char) }

    deinit {
        unregister()
        if let handler { RemoveEventHandler(handler) }
    }
}
