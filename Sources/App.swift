import AppKit
import SwiftUI
import UserNotifications

/// A borderless window that can still take key presses, so typing on the overlay goes nowhere else.
final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func keyDown(with event: NSEvent) {}
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let state = ShadeState()
    let monitor = AgentMonitor()
    let vault = VaultMonitor()
    let quiet = QuietDetector()
    private var pendingDone: [AgentSession] = []
    private var eventMonitor: Any?
    private var overlays: [(id: UInt32, window: NSWindow)] = []
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var hotKey: HotKey?
    private var poll: Timer?
    private var wasBusy = false
    private var previousApp: NSRunningApplication?
    private var shownAutomatically = false
    private var screensAsleep = false

    func applicationDidFinishLaunching(_ note: Notification) {
        // Testing aid: `-snapshotSettings out.png -settingsPane look` saves a picture of Settings and quits.
        if let out = UserDefaults.standard.string(forKey: "snapshotSettings") {
            state.persist = false
            monitor.demo = true
            // `-snapshotAppearance dark|light` draws this run only in that appearance; the system setting is left alone.
            if let look = UserDefaults.standard.string(forKey: "snapshotAppearance") {
                NSApp.appearance = NSAppearance(named: look == "dark" ? .darkAqua : .aqua)
            }
            openSettings()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                func scrollers(_ v: NSView) -> [NSScrollView] { ((v as? NSScrollView).map { [$0] } ?? []) + v.subviews.flatMap(scrollers) }
                let content = self?.settingsWindow?.contentView
                if let view = content, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    // The window's own backdrop is not part of the cached view; lay it under, in the window's appearance.
                    let picture = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: rep.pixelsWide, pixelsHigh: rep.pixelsHigh,
                                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) ?? rep
                    picture.size = rep.size
                    if picture !== rep, let ctx = NSGraphicsContext(bitmapImageRep: picture) {
                        NSGraphicsContext.saveGraphicsState()
                        NSGraphicsContext.current = ctx
                        view.effectiveAppearance.performAsCurrentDrawingAppearance {
                            NSColor.windowBackgroundColor.setFill()
                            view.bounds.fill()
                        }
                        rep.draw(in: view.bounds, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: false, hints: nil)
                        NSGraphicsContext.restoreGraphicsState()
                    }
                    try? picture.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
                }
                NSApp.terminate(nil)
            }
            return
        }

        buildMenu()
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
                    if asleep { self?.hideOverlay() }
                }
            }
        }
        // Displays connected, disconnected or rearranged while the overlay shows.
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.reconcileOverlays() }
        }
        if UserDefaults.standard.bool(forKey: "openSettings") { openSettings() }
        if UserDefaults.standard.bool(forKey: "showOverlay") { showOverlay(automatic: false) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    private func applySettings() {
        statusItem?.isVisible = state.settings.showMenuIcon
        monitor.demo = state.settings.demo
        monitor.silence = state.settings.silence
        monitor.enabled = Set(Harness.allCases).subtracting(state.settings.disabledHarnesses)
        vault.path = state.settings.vaultPath ?? VaultMonitor.defaultPath
        if state.settings.hotKey, hotKey == nil {
            hotKey = HotKey { [weak self] in Task { @MainActor in self?.toggleOverlay() } }
        } else if !state.settings.hotKey {
            hotKey = nil
        }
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
        guard s.notify != .off else { return }
        let real = done.filter { ($0.workedFor ?? 0) >= max(15, s.minWork) }
        guard !real.isEmpty else { return }
        if s.notifyOnlyAway && idleSeconds < 60 && state.shownAt == nil { return }
        if s.notify == .all {
            pendingDone += real
            guard !monitor.isBusy else { return }
            let list = pendingDone
            pendingDone = []
            post(title: list.count == 1 ? "\(list[0].title) is done" : "All \(list.count) agents are done",
                 body: list.count == 1 ? line(list[0]) : list.prefix(4).map(line).joined(separator: "\n"))
        } else {
            for d in real { post(title: d.ended ? "\(d.title) is done" : "\(d.title) went quiet", body: line(d)) }
        }
    }

    private func line(_ d: AgentSession) -> String {
        let mins = Int(((d.workedFor ?? 0) / 60).rounded())
        let how = d.ended ? "finished" : "may be waiting for you"
        return "\(d.harness.name) · \(d.model.name) · \(how) after \(mins < 1 ? "under a minute" : "\(mins) min")"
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
        previousApp = NSWorkspace.shared.frontmostApplication
        state.shownAt = Date()
        applyPlan(plan, screens: screens)
        NSApp.activate()
        overlays.first?.window.makeKey()
        NSCursor.setHiddenUntilMouseMoves(true)
        let explore = state.settings.interaction == .explore
        // Explore: the mouse works on the overlay, other keys go nowhere (⌘C still copies), Esc returns.
        // Otherwise: Escape, any key, a click, a scroll or a mouse move all bring you straight back.
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown,
                                                                   .mouseMoved, .scrollWheel, .flagsChanged]) { [weak self] event in
            guard let self, let shown = self.state.shownAt else { return event }
            if event.type == .keyDown && event.keyCode == 53 { self.hideOverlay(byYou: true); return nil }
            if explore {
                if event.type == .keyDown { return event.modifierFlags.contains(.command) ? event : nil }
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
        if !overlays.contains(where: { $0.window.isKeyWindow }) { overlays.first?.window.makeKey() }
        overlays.forEach { if $0.window.alphaValue < 1 { $0.window.animator().alphaValue = 1 } }
    }

    private func makeOverlayWindow(on screen: NSScreen) -> NSWindow {
        let win = OverlayWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        win.setFrame(screen.frame, display: false)
        win.level = .screenSaver
        win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        win.isOpaque = state.settings.backdrop == .space
        win.backgroundColor = state.settings.backdrop == .space ? .black : .clear
        win.hasShadow = false
        win.isReleasedWhenClosed = false
        win.alphaValue = 0
        win.acceptsMouseMovedEvents = true
        let host = NSHostingView(rootView: OverlayRoot(state: state, monitor: monitor, vault: vault,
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
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            closing.forEach { $0.animator().alphaValue = 0 }
        }, completionHandler: {
            Task { @MainActor in closing.forEach { $0.orderOut(nil); $0.contentView = nil } }
        })
        if settingsWindow?.isVisible != true { previousApp?.activate() }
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

    @objc func openSettings() {
        if settingsWindow == nil {
            let host = NSHostingController(rootView: SettingsView(state: state, monitor: monitor, vault: vault, quiet: quiet,
                                                                  askNotifications: { [weak self] in self?.requestNotifications() },
                                                                  preview: { [weak self] in self?.showOverlay(automatic: false) }))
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
    }

    @objc private func showAbout() {
        let info = AboutInfo.current
        let body = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.paragraphSpacing = 6
        let credits = NSAttributedString(string: AboutInfo.credits,
                                         attributes: [.font: body, .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: para])
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: credits, .applicationName: info.name, .applicationIcon: info.icon,
            .applicationVersion: info.version, .version: info.build,
            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): info.copyright,
        ])
    }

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
        let show = item("Show Overlay Now", #selector(showOverlayNow), key: "a")
        show.keyEquivalentModifierMask = [.control, .option, .command]
        _ = item("Show When I Step Away", #selector(toggleIdle), on: state.settings.showWhenIdle)
        if let until = state.pausedUntil, until > Date() {
            _ = item("Paused until \(until.formatted(date: .omitted, time: .shortened)) · Resume", #selector(resume))
        } else {
            _ = item("Pause for 1 Hour", #selector(pauseHour))
        }
        _ = item("Demo Agents", #selector(toggleDemo), on: state.settings.demo)
        menu.addItem(.separator())
        _ = item("About Agentshade", #selector(showAbout))
        _ = item("Settings…", #selector(openSettings), key: ",")
        menu.addItem(NSMenuItem(title: "Quit Agentshade", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .list])
    }
}
