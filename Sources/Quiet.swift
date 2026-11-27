import AppKit
import CoreAudio
import CoreMediaIO
import EventKit
import IOKit.pwr_mgt
import Darwin

/// Moments when the overlay must not appear by itself: meetings, calls, presentations and videos, quiet hours.
@MainActor
final class QuietDetector {
    private let store = EKEventStore()

    var calendarAccess: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    func requestCalendar(_ done: @escaping @MainActor (Bool) -> Void) {
        store.requestFullAccessToEvents { granted, _ in Task { @MainActor in done(granted) } }
    }

    /// Why the overlay should stay away right now, in words for the menu and Settings; nil when it may show.
    func reason(_ s: ShadeSettings, now: Date = Date()) -> String? {
        if s.quietHours, inHours(s, now) { return "Quiet hours until \(endLabel(s))" }
        if s.quietMeetings, inMeeting(now) { return "In a calendar meeting" }
        if s.quietCalls {
            if cameraInUse() { return "On a call (camera in use)" }
            if microphoneInUse() { return "On a call (microphone in use)" }
        }
        if s.quietDisplayAwake, let app = displayKeptAwakeBy() { return "\(app) is playing or presenting" }
        return nil
    }

    // MARK: Hours

    private func minutes(_ d: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return c.hour! * 60 + c.minute!
    }

    func inHours(_ s: ShadeSettings, _ now: Date) -> Bool {
        let m = minutes(now), from = s.quietFrom, to = s.quietTo
        return from <= to ? (m >= from && m < to) : (m >= from || m < to)   // overnight ranges wrap
    }

    private func endLabel(_ s: ShadeSettings) -> String { String(format: "%02d:%02d", s.quietTo / 60, s.quietTo % 60) }

    // MARK: Calendar

    func inMeeting(_ now: Date) -> Bool {
        guard calendarAccess else { return false }
        let pred = store.predicateForEvents(withStart: now.addingTimeInterval(-12 * 3600), end: now.addingTimeInterval(60), calendars: nil)
        return store.events(matching: pred).contains { e in
            !e.isAllDay && e.availability != .free && e.startDate <= now && e.endDate > now
        }
    }

    // MARK: Calls

    func microphoneInUse() -> Bool {
        var id = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice,
                                              mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id) == noErr, id != 0 else { return false }
        var running: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        addr.mSelector = kAudioDevicePropertyDeviceIsRunningSomewhere
        guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &running) == noErr else { return false }
        return running != 0
    }

    func cameraInUse() -> Bool {
        var addr = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
                                             mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                             mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(CMIOObjectID(kCMIOObjectSystemObject), &addr, 0, nil, &size) == noErr, size > 0 else { return false }
        var devices = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &addr, 0, nil, size, &used, &devices) == noErr else { return false }
        for dev in devices {
            var a = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
                                              mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeWildcard),
                                              mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementWildcard))
            var running: UInt32 = 0
            var got: UInt32 = 0
            if CMIOObjectGetPropertyData(dev, &a, 0, nil, UInt32(MemoryLayout<UInt32>.size), &got, &running) == noErr, running != 0 { return true }
        }
        return false
    }

    // MARK: Video and presentations

    /// The app keeping the display awake, as video players, browsers playing video, call apps and Keynote do.
    /// Only apps with a Dock icon count, so background tools such as `caffeinate` (often started by agents) never do.
    func displayKeptAwakeBy() -> String? {
        var raw: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
              let dict = raw?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else { return nil }
        let mine = ProcessInfo.processInfo.processIdentifier
        for (pid, list) in dict where pid.int32Value != mine {
            let display = list.contains { ["PreventUserIdleDisplaySleep", "NoDisplaySleepAssertion"].contains($0["AssertType"] as? String ?? "") }
            guard display, let app = runningApp(owning: pid_t(pid.int32Value)), app.activationPolicy == .regular,
                  !Self.harnessApps.contains(app.localizedName ?? "") else { continue }
            return app.localizedName ?? "An app"
        }
        return nil
    }

    /// Agent apps may keep the display awake while they work; that is no reason for quiet.
    private static let harnessApps: Set<String> = ["Claude", "Craft Agents", "Codex", "Antigravity", "Cursor", "Yab", "Terminal", "iTerm2", "Ghostty", "Warp"]

    /// Browsers and others hold assertions from helper processes; walk up to the app that owns them.
    private func runningApp(owning pid: pid_t) -> NSRunningApplication? {
        var p = pid
        for _ in 0..<4 {
            if let app = NSRunningApplication(processIdentifier: p), app.activationPolicy == .regular { return app }
            var info = proc_bsdinfo()
            guard proc_pidinfo(p, PROC_PIDTBSDINFO, 0, &info, Int32(MemoryLayout<proc_bsdinfo>.size)) > 0 else { return nil }
            let parent = pid_t(info.pbi_ppid)
            if parent <= 1 { return NSRunningApplication(processIdentifier: p) }
            p = parent
        }
        return nil
    }
}
