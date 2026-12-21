import AppKit
import SwiftUI

/// Records a shortcut: click it, press the keys. Esc cancels, Delete clears.
struct ShortcutField: NSViewRepresentable {
    var shortcut: Shortcut
    var onChange: (Shortcut) -> Void
    var onRecording: (Bool) -> Void

    func makeNSView(context: Context) -> ShortcutRecorderView {
        let view = ShortcutRecorderView()
        view.shortcut = shortcut
        view.onChange = onChange
        view.onRecording = onRecording
        return view
    }

    func updateNSView(_ view: ShortcutRecorderView, context: Context) {
        view.onChange = onChange
        view.onRecording = onRecording
        if view.shortcut != shortcut { view.shortcut = shortcut }
    }
}

final class ShortcutRecorderView: NSView {
    var shortcut = Shortcut.none { didSet { refresh() } }
    var onChange: (Shortcut) -> Void = { _ in }
    var onRecording: (Bool) -> Void = { _ in }

    private let label = NSTextField(labelWithString: "")
    private var recording = false { didSet { if recording != oldValue { onRecording(recording); refresh() } } }
    private var held: NSEvent.ModifierFlags = []

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.borderWidth = 1
        label.alignment = .center
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
        ])
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        refresh()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var acceptsFirstResponder: Bool { true }
    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        layer?.borderColor = (recording ? NSColor.controlAccentColor : NSColor.separatorColor).cgColor
        layer?.borderWidth = recording ? 2 : 1
    }

    private func refresh() {
        let text: String
        if recording {
            let live = Shortcut(keyCode: 0, flags: held).modifierSymbols
            text = live.isEmpty ? "Type the keys…" : live + "…"
        } else {
            text = shortcut.isNone ? "Record Shortcut" : shortcut.display()
        }
        label.stringValue = text
        label.textColor = recording || shortcut.isNone ? .secondaryLabelColor : .labelColor
        setAccessibilityLabel(shortcut.isNone ? "Shortcut: none" : "Shortcut: \(shortcut.display())")
        needsDisplay = true
        needsLayout = true
        updateLayer()
    }

    override func mouseDown(with event: NSEvent) {
        if recording { recording = false; return }
        window?.makeFirstResponder(self)
        held = []
        recording = true
    }

    override func accessibilityPerformPress() -> Bool {
        window?.makeFirstResponder(self)
        held = []
        recording = true
        return true
    }

    override func resignFirstResponder() -> Bool {
        recording = false
        return super.resignFirstResponder()
    }

    override func flagsChanged(with event: NSEvent) {
        guard recording else { return super.flagsChanged(with: event) }
        held = event.modifierFlags.intersection([.command, .option, .control, .shift])
        refresh()
    }

    // ⌘ combinations arrive here before keyDown.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard recording, window?.firstResponder === self else { return super.performKeyEquivalent(with: event) }
        take(event)
        return true
    }

    override func keyDown(with event: NSEvent) {
        guard recording else {
            // Space or Return starts recording from the keyboard.
            if event.keyCode == 49 || event.keyCode == 36 { held = []; recording = true } else { super.keyDown(with: event) }
            return
        }
        take(event)
    }

    private func take(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        recording = false
        if flags.isEmpty, event.keyCode == 53 { return }                                  // Esc cancels
        if flags.isEmpty, event.keyCode == 51 || event.keyCode == 117 { onChange(.none); return } // Delete clears
        onChange(Shortcut(keyCode: event.keyCode, flags: flags))
    }
}
