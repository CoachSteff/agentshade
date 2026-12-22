import AppKit
import SwiftUI
import UserNotifications

/// A borderless window that can still take key presses, so typing on the overlay goes nowhere else.
/// A non-activating panel, because macOS refuses to bring an app to the front that comes up by itself, without a click
/// or key press from you: an ordinary window then leaves every key you type with the app behind the overlay.
final class OverlayWindow: NSPanel {
    convenience init(frame: CGRect, defer flag: Bool = false) {
        self.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: flag)
        hidesOnDeactivate = false
    }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func keyDown(with event: NSEvent) {}

    /// ⌘C copies the text selected in an Explore panel. Usually Edit › Copy does that, but a menu bar app has no Edit menu.
    /// Every other key keeps its way: nowhere.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock)
        guard modifiers == .command, event.charactersIgnoringModifiers?.lowercased() == "c" else { return super.performKeyEquivalent(with: event) }
        firstResponder?.tryToPerform(#selector(NSText.copy(_:)), with: self)
        return true
    }
}

/// Takes the click that also brings its window forward: the first click on the shade opens what is under it,
/// also when another app is in front or the window on another display is the key one.
final class OverlayHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let state = ShadeState()
    let monitor = AgentMonitor()
    let vault = VaultMonitor()
    let quiet = QuietDetector()
    private var batcher = NotificationBatcher()
    private var eventMonitor: Any?
    private var exploreModel = ExploreModel()
    private var overlays: [(id: UInt32, window: NSWindow)] = []
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var shortcuts: ShortcutController?
    private var poll: Timer?
    private var wasBusy = false
    private var previousApp: NSRunningApplication?
    private var shownAutomatically = false
    private var screensAsleep = false
    private lazy var updates = UpdateChecker.forApp()
    private let settingsNavigation = SettingsNavigation(initial: UserDefaults.standard.string(forKey: "settingsPane"))
    private var updateTimer: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.mainMenu = MainMenu.make()
        // Testing aid: `-snapshotSettings out.png -settingsPane look` saves a picture of Settings and quits.
        if let out = UserDefaults.standard.string(forKey: "snapshotSettings") {
            state.persist = false
            monitor.demo = true
            // `-snapshotAppearance dark|light` draws this run only in that appearance; the system setting is left alone.
            if let look = UserDefaults.standard.string(forKey: "snapshotAppearance") {
                NSApp.appearance = NSAppearance(named: look == "dark" ? .darkAqua : .aqua)
            }
            if let name = UserDefaults.standard.string(forKey: "settingsPane"), Pane.named(name) == nil {
                FileHandle.standardError.write(Data("Unknown pane \"\(name)\"; one of \(Pane.allCases.map(\.rawValue).joined(separator: ", "))\n".utf8))
                exit(2)
            }
            // Only a simulated answer (`-simulatedLatestVersion`) shows a notice here: a snapshot never asks GitHub.
            if UserDefaults.standard.string(forKey: "simulatedLatestVersion") != nil { updates.checkNow() }
            // `-simulatedShortcutClash YES` shows the warning for ⌃⌥⌘K held exclusively by another app; nothing is registered.
            if UserDefaults.standard.bool(forKey: "simulatedShortcutClash") {
                state.shortcutWarning = SimulatedClash.warning(keeping: state.settings.shortcut)
            }
            // `-simulatedHarness /tmp/otter` lists a made-up harness of your own on that folder instead of the real ones.
            if let folder = UserDefaults.standard.string(forKey: "simulatedHarness") {
                state.settings.customHarnesses = [CustomHarness(name: "Otter", symbol: .bolt, folder: folder)]
            }
            openSettings()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                // `-snapshotScale 2` saves a Retina picture, twice the pixel size.
                let scale = SettingsSnapshot.scale(UserDefaults.standard.integer(forKey: "snapshotScale"))
                if let window = self?.settingsWindow.map({ $0.attachedSheet ?? $0 }), !SettingsSnapshot.save(window, scale: scale, to: URL(fileURLWithPath: out)) {
                    FileHandle.standardError.write(Data("Could not capture the Settings window\n".utf8))
                }
                NSApp.terminate(nil)
            }
            return
        }

        buildMenu()
        startShortcut()
        applySettings()
        state.onSettingsChange = { [weak self] in self?.applySettings() }
        monitor.onChange = { [weak self] in self?.agentsChanged() }
        monitor.onFinished = { [weak self] done in self?.announce(done) }
        UNUserNotificationCenter.current().delegate = self
        if state.settings.notify != .off { requestNotifications() }
        monitor.start()
        vault.start()
        schedulePoll(fast: false)

        let ws = NSWorkspace.shared.notificationCenter
        for (name, asleep) in [(NSWorkspace.screensDidSleepNotification, true), (NSWorkspace.screensDidWakeNotification, false)] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.screensAsleep = asleep
                    if asleep { self?.hideOverlay() } else { self?.checkForUpdatesIfDue() }
                }
            }
        }
        // Displays connected, disconnected or rearranged while the overlay shows.
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.reconcileOverlays() }
        }
        // The daily check runs at launch, on wake and from this hourly timer; each asks only when a day has passed.
        updateTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkForUpdatesIfDue() }
        }
        if UserDefaults.standard.bool(forKey: "openSettings") { openSettings() }
        if UserDefaults.standard.bool(forKey: "showOverlay") { showOverlay(automatic: false) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    // MARK: The shortcut

    private func startShortcut() {
        let controller = ShortcutController(registrar: HotKey { [weak self] in Task { @MainActor in self?.toggleOverlay() } })
        shortcuts = controller
        state.shortcutWarning = controller.start(state.settings.shortcut)
        state.requestShortcut = { [weak self] new in self?.changeShortcut(to: new) }
        state.recordingShortcut = { [weak self] recording in
            if recording { self?.shortcuts?.suspend() } else { self?.shortcuts?.resume() }
        }
    }

    /// A new shortcut works at once and is saved; one macOS refuses leaves the previous one working and a warning in Settings.
    private func changeShortcut(to new: Shortcut) {
        guard let shortcuts else { return }
        state.shortcutWarning = shortcuts.change(to: new)
        if state.shortcutWarning == nil { state.settings.shortcut = new }
    }

    private func checkForUpdatesIfDue() { updates.checkIfDue(automatic: state.settings.checkForUpdates) }

    private func applySettings() {
        statusItem?.isVisible = state.settings.showMenuIcon
        checkForUpdatesIfDue()
        monitor.demo = state.settings.demo
        monitor.silence = state.settings.silence
        monitor.enabled = Set(Harness.allCases).subtracting(state.settings.disabledHarnesses)
        monitor.custom = state.settings.customHarnesses
        vault.path = state.settings.vaultPath ?? VaultMonitor.defaultPath
        updateIcon()
    }

    // MARK: When to show

    private func agentsChanged() {
        updateIcon()
        let busy = monitor.isBusy
        if !busy { state.dismissedDuringWork = false }
        // "As soon as an agent starts" waits for the minimum stretch of work too, so a quick question stays quiet.
        let longEnough = busy && monitor.longestRun >= state.settings.minWork
        if longEnough && !wasBusy && state.settings.showWhenAgentStarts && overlays.isEmpty && mayShowByItself { showOverlay(automatic: true) }
        wasBusy = longEnough
    }

    private func schedulePoll(fast: Bool) {
        poll?.invalidate()
        poll = Timer.scheduledTimer(withTimeInterval: fast ? 0.2 : 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.evaluate() }
        }
    }

    /// Seconds since the last keyboard, mouse or trackpad input. No permission needed.
    private var idleSeconds: Double {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    }

    private func evaluate() {
        let idle = idleSeconds
        if let shown = state.shownAt {
            // Any input after a short grace period brings you back (the event monitor usually gets there first).
            if state.settings.interaction == .leave, Date().timeIntervalSince(shown) > 1.2 && idle < 0.4 { hideOverlay(byYou: true); return }
            if shownAutomatically, state.settings.whenDone == .hide, !monitor.isBusy,
               let done = monitor.lastFinished, Date().timeIntervalSince(done) > 6 { hideOverlay() }
            return
        }
        guard !screensAsleep, state.settings.showWhenIdle, monitor.isBusy, idle >= state.settings.awayDelay,
              monitor.longestRun >= state.settings.minWork, mayShowByItself else { return }
        showOverlay(automatic: true)
    }

    /// Pause, a dismissal that should stick, or a quiet time (meeting, call, video, quiet hours).
    private var mayShowByItself: Bool {
        if let until = state.pausedUntil, until > Date() { return false }
        if state.settings.quietAfterDismiss && state.dismissedDuringWork { return false }
        return quiet.reason(state.settings) == nil
    }

    // MARK: Notifications

    func requestNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Tells you when agents stop: each one, or once when the last one is done.
    private func announce(_ done: [AgentSession]) {
        let s = state.settings
        let away = !(s.notifyOnlyAway && idleSeconds < 60 && state.shownAt == nil)
        for n in batcher.finished(done, stillWorking: monitor.isBusy, mayAnnounce: away, notify: s.notify, minWork: s.minWork) {
            post(title: n.title, body: n.body)
        }
    }

    private func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        if state.settings.chime { NSSound(named: "Glass")?.play() }
    }

    // MARK: Overlay

    @objc func showOverlayNow() { showOverlay(automatic: false) }

    private func toggleOverlay() {
        if state.shownAt == nil { showOverlay(automatic: false) } else { hideOverlay(byYou: true) }
    }

    private static func displayID(_ screen: NSScreen) -> UInt32? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }

    /// What the overlay should look like right now, from the connected displays.
    private func overlayPlan() -> (plan: OverlayPlan, screens: [UInt32: NSScreen]) {
        var screens: [UInt32: NSScreen] = [:]
        var ids: [UInt32] = []
        for screen in NSScreen.screens {
            guard let id = Self.displayID(screen), screens[id] == nil else { continue }
            screens[id] = screen
            ids.append(id)
        }
        let plan = OverlayPlan.make(displays: ids, main: NSScreen.main.flatMap(Self.displayID), everyDisplay: state.settings.everyDisplay,
                                    asleep: screensAsleep, existing: overlays.map(\.id))
        return (plan, screens)
    }

    private func showOverlay(automatic: Bool) {
        guard overlays.isEmpty else { return }
        let (plan, screens) = overlayPlan()
        // Asleep or no display: nothing to cover, so nothing is shown and no state changes.
        guard !plan.target.isEmpty else { return }
        shownAutomatically = automatic
        exploreModel = ExploreModel()
        previousApp = NSWorkspace.shared.frontmostApplication
        state.shownAt = Date()
        applyPlan(plan, screens: screens)
        updatePreview()
        // Works after the shortcut or a menu click; shown by itself, the other app stays in front and the panel still gets the keys.
        NSApp.activate()
        overlays.first?.window.makeKey()
        NSCursor.setHiddenUntilMouseMoves(true)
        let explore = state.settings.interaction == .explore
        // Explore: the mouse works on the overlay, other keys go nowhere (⌘C still copies), Esc returns.
        // Otherwise: Escape, any key, a click, a scroll or a mouse move all bring you straight back.
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown,
                                                                   .mouseMoved, .scrollWheel, .flagsChanged]) { [weak self] event in
            guard let self, let shown = self.state.shownAt else { return event }
            if event.type == .keyDown && event.keyCode == 53 {
                // Explore: Esc closes an open panel first, then the overlay.
                if explore, self.exploreModel.focus.back() == .closedPanel { return nil }
                self.hideOverlay(byYou: true); return nil
            }
            if explore {
                if event.type == .keyDown {
                    if event.modifierFlags.contains(.command) { return event }
                    _ = self.exploreModel.handle(keyCode: event.keyCode, shift: event.modifierFlags.contains(.shift))
                    return nil
                }
                return event
            }
            let grace = event.type == .mouseMoved ? 1.2 : 0.3
            if Date().timeIntervalSince(shown) > grace || event.keyCode == 53 { self.hideOverlay(byYou: true) }
            return nil
        }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.9
            overlays.forEach { $0.window.animator().alphaValue = 1 }
        }
        schedulePoll(fast: true)
    }

    /// Opens and retires windows as the plan says; windows that stay follow their display's frame.
    private func applyPlan(_ plan: OverlayPlan, screens: [UInt32: NSScreen]) {
        var retired = plan.retire
        var kept: [(id: UInt32, window: NSWindow)] = []
        for entry in overlays {
            if let i = retired.firstIndex(of: entry.id) {
                retired.remove(at: i)
                entry.window.orderOut(nil)
                entry.window.contentView = nil
            } else {
                if let frame = screens[entry.id]?.frame, entry.window.frame != frame { entry.window.setFrame(frame, display: true) }
                kept.append(entry)
            }
        }
        overlays = kept
        for id in plan.open {
            guard let screen = screens[id] else { continue }
            let win = makeOverlayWindow(on: screen)
            overlays.append((id, win))
            win.makeKeyAndOrderFront(nil)
        }
    }

    /// Display configuration changed: keep exactly one window per intended display, or leave if none is left.
    private func reconcileOverlays() {
        guard state.shownAt != nil else { return }
        let (plan, screens) = overlayPlan()
        if plan.target.isEmpty { hideOverlay(); return }
        applyPlan(plan, screens: screens)
        updatePreview()
        if !overlays.contains(where: { $0.window.isKeyWindow }) { overlays.first?.window.makeKey() }
        overlays.forEach { if $0.window.alphaValue < 1 { $0.window.animator().alphaValue = 1 } }
    }

    private func makeOverlayWindow(on screen: NSScreen) -> NSWindow {
        let win = OverlayWindow(frame: screen.frame)
        win.setFrame(screen.frame, display: false)
        win.level = .screenSaver
        win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        win.isOpaque = state.settings.backdrop == .space
        win.backgroundColor = state.settings.backdrop == .space ? .black : .clear
        win.hasShadow = false
        win.isReleasedWhenClosed = false
        win.alphaValue = 0
        win.acceptsMouseMovedEvents = true
        let host = OverlayHostingView(rootView: OverlayRoot(state: state, monitor: monitor, vault: vault, model: exploreModel,
                                                            leave: { [weak self] in self?.hideOverlay(byYou: true) }))
        if state.settings.backdrop == .frosted {
            let blur = NSVisualEffectView(frame: CGRect(origin: .zero, size: screen.frame.size))
            blur.material = .hudWindow
            blur.blendingMode = .behindWindow
            blur.state = .active
            blur.appearance = NSAppearance(named: .darkAqua)
            host.frame = blur.bounds
            host.autoresizingMask = [.width, .height]
            blur.addSubview(host)
            win.contentView = blur
        } else {
            win.contentView = host
        }
        return win
    }

    private func hideOverlay(byYou: Bool = false) {
        guard !overlays.isEmpty else { return }
        if byYou && monitor.isBusy { state.dismissedDuringWork = true }
        if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
        eventMonitor = nil
        let closing = overlays.map(\.window)
        overlays = []
        state.shownAt = nil
        updatePreview()
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            closing.forEach { $0.animator().alphaValue = 0 }
        }, completionHandler: {
            Task { @MainActor in closing.forEach { $0.orderOut(nil); $0.contentView = nil } }
        })
        // Also with Settings open behind your app; coming from Settings itself, `previousApp` is Agentshade.
        previousApp?.activate()
        schedulePoll(fast: false)
    }

    // MARK: Menu bar

    private func buildMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // Lets macOS and menu bar managers such as Thaw remember where you put it.
        statusItem.autosaveName = "Agentshade"
        statusItem.menu = NSMenu()
        statusItem.menu?.delegate = self
        updateIcon()
    }

    private func updateIcon() {
        let name = monitor.isBusy ? "brain.fill" : "brain"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Agentshade")
            ?? NSImage(systemSymbolName: "brain", accessibilityDescription: "Agentshade")
        if statusItem?.button?.image != image { statusItem?.button?.image = image }
    }

    @objc func openSettings() { openSettings(on: nil) }

    /// The one way into Settings: opens the window if needed, switches to `pane` (nil keeps the current one)
    /// and brings it to the front, also when it is already open behind other windows.
    func openSettings(on pane: Pane?) {
        settingsNavigation.show(pane)
        if settingsWindow == nil {
            let host = NSHostingController(rootView: SettingsView(state: state, monitor: monitor, vault: vault, quiet: quiet, updates: updates,
                                                                  navigation: settingsNavigation,
                                                                  askNotifications: { [weak self] in self?.requestNotifications() },
                                                                  preview: { [weak self] in self?.showOverlay(automatic: false) },
                                                                  checkForUpdates: { [weak self] in self?.checkForUpdates() }))
            let win = NSWindow(contentViewController: host)
            win.title = "Agentshade"
            win.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            win.setContentSize(NSSize(width: 880, height: 780))
            win.minSize = NSSize(width: 740, height: 540)
            win.isReleasedWhenClosed = false
            win.delegate = self
            win.center()
            settingsWindow = win
        }
        // A menu bar app is not always allowed to take the front on its own; insist, since you asked for it.
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()
        updatePreview()
    }

    /// The preview in Settings animates only while it can be seen: a TimelineView keeps drawing in a closed window.
    private func updatePreview() {
        guard let win = settingsWindow else { return }
        let onScreen = win.isVisible && !win.isMiniaturized && win.occlusionState.contains(.visible)
        let runs = SettingsPreview.runs(onScreen: onScreen, windowDisplay: win.screen.flatMap(Self.displayID), shaded: overlays.map(\.id))
        if settingsNavigation.previewRuns != runs { settingsNavigation.previewRuns = runs }
    }

    // Closing, miniaturising, hiding, switching Spaces and covering the window all change its occlusion state.
    func windowDidChangeOcclusionState(_ note: Notification) { updatePreview() }
    func windowDidChangeScreen(_ note: Notification) { updatePreview() }

    /// An open sheet would otherwise refuse Quit with a beep.
    func window(_ window: NSWindow, willPositionSheet sheet: NSWindow, using rect: NSRect) -> NSRect {
        sheet.preventsApplicationTerminationWhenModal = false
        return rect
    }

    /// The menu's About item shows the About pane of Settings, which holds everything the standard panel did.
    @objc private func showAbout() { openSettings(on: .about) }

    /// The menu item and Check Now in Settings: always asks, whatever the automatic setting, and says what it found.
    @objc private func checkForUpdates() {
        updates.checkNow { outcome in
            let alert = NSAlert()
            switch outcome {
            case .available(let release):
                alert.messageText = "Agentshade \(release.version.display) is available"
                alert.informativeText = "You have \(AboutInfo.current.version). The release page has the download."
                alert.addButton(withTitle: "View Release")
                alert.addButton(withTitle: "Later")
            case .upToDate:
                alert.messageText = "Agentshade is up to date"
                alert.informativeText = "Version \(AboutInfo.current.version) is the latest release."
            case .failed:
                alert.messageText = "Could not check for updates"
                alert.informativeText = "GitHub did not answer. Try again later."
            }
            NSApp.activate()
            if alert.runModal() == .alertFirstButtonReturn, case .available(let release) = outcome {
                NSWorkspace.shared.open(release.url)
            }
        }
    }

    @objc private func openRelease() {
        if let url = updates.available?.url { NSWorkspace.shared.open(url) }
    }

    @objc private func sendFeedback() { NSWorkspace.shared.open(Feedback.bugReportURL(for: .current)) }

    @objc private func toggleIdle() { state.settings.showWhenIdle.toggle() }
    @objc private func pauseHour() { state.pausedUntil = Date().addingTimeInterval(3600) }
    @objc private func resume() { state.pausedUntil = nil }
    @objc private func toggleDemo() { state.settings.demo.toggle() }
}

extension AppDelegate: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func item(_ title: String, _ action: Selector?, on: Bool? = nil, key: String = "") -> NSMenuItem {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
            i.target = self
            if let on { i.state = on ? .on : .off }
            if action == nil { i.isEnabled = false }
            menu.addItem(i)
            return i
        }
        let working = monitor.working
        if let why = quiet.reason(state.settings) {
            let q = item("Quiet: \(why)", nil)
            q.image = NSImage(systemSymbolName: "moon.zzz.fill", accessibilityDescription: nil)
        }
        _ = item(working.isEmpty ? "No agents working" : "\(working.count) \(working.count == 1 ? "agent" : "agents") working", nil)
        for s in working.prefix(12) {
            let i = item("\(s.harness.name) · \(s.title)" + (s.activity.map { " · \($0)" } ?? ""), nil)
            i.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(paletteColors: [NSColor(s.model.color)]).applying(.init(pointSize: 7, weight: .regular)))
        }
        menu.addItem(.separator())
        let active = shortcuts?.active ?? .none
        let show = item("Show Overlay Now", #selector(showOverlayNow), key: active.menuKey())
        show.keyEquivalentModifierMask = active.modifierFlags
        _ = item("Show When I Step Away", #selector(toggleIdle), on: state.settings.showWhenIdle)
        if let until = state.pausedUntil, until > Date() {
            _ = item("Paused until \(until.formatted(date: .omitted, time: .shortened)) · Resume", #selector(resume))
        } else {
            _ = item("Pause for 1 Hour", #selector(pauseHour))
        }
        _ = item("Demo Agents", #selector(toggleDemo), on: state.settings.demo)
        menu.addItem(.separator())
        _ = item("About Agentshade", #selector(showAbout))
        if let title = updates.menuTitle { _ = item(title, #selector(openRelease)) }
        _ = item("Check for Updates…", #selector(checkForUpdates))
        _ = item("Send Feedback…", #selector(sendFeedback))
        _ = item("Settings…", #selector(openSettings as () -> Void), key: ",")
        menu.addItem(NSMenuItem(title: "Quit Agentshade", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .list])
    }
}
