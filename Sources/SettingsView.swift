import ServiceManagement
import SwiftUI

enum Pane: String, CaseIterable, Identifiable {
    case overlay, quiet, notify, look, agents, general, about
    var id: String { rawValue }
    var title: String {
        switch self {
        case .quiet: "Quiet Times"
        case .notify: "Notifications"
        default: rawValue.capitalized
        }
    }
    /// The pane a `-settingsPane` argument names, by its key (`notify`) or its title (`Notifications`, `quiet times`).
    static func named(_ name: String?) -> Pane? {
        let key = (name ?? "").lowercased().filter { $0.isLetter }
        return allCases.first { $0.rawValue == key || $0.title.lowercased().filter { $0.isLetter } == key }
    }
    var symbol: String {
        switch self {
        case .overlay: "rectangle.inset.filled.on.rectangle"
        case .quiet: "moon.zzz.fill"
        case .notify: "bell.badge.fill"
        case .look: "sparkles"
        case .agents: "brain"
        case .general: "gearshape.fill"
        case .about: "info.circle.fill"
        }
    }
    var tint: Color {
        switch self {
        case .overlay: .shade
        case .quiet: Color(hex: "4B5BD6")
        case .notify: Color(hex: "F06A4D")
        case .look: Color(hex: "E0609A")
        case .agents: Color(hex: "1FA8C9")
        case .general: .gray
        case .about: .shade
        }
    }
}

struct SettingsView: View {
    @Bindable var state: ShadeState
    let monitor: AgentMonitor
    let vault: VaultMonitor
    let quiet: QuietDetector
    let updates: UpdateChecker
    @Bindable var navigation: SettingsNavigation
    var askNotifications: () -> Void
    var preview: () -> Void
    var checkForUpdates: () -> Void

    private var pane: Pane { navigation.pane }

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $navigation.pane) { p in
                Label {
                    Text(p.title)
                } icon: {
                    Image(systemName: p.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(p.tint.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .tag(p)
                .padding(.vertical, 3)
            }
            .navigationSplitViewColumnWidth(190)
        } detail: {
            VStack(spacing: 0) {
                // Pinned above the scrolling cards, so it stays in view while you edit further down.
                if pane != .about {
                    PreviewCard(state: state, monitor: monitor, vault: vault, runs: navigation.previewRuns, fullScreen: preview)
                        .frame(height: 230)
                        .padding(.horizontal, 24).padding(.vertical, 16)
                    Divider()
                }
                ScrollViewReader { scroller in ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        switch pane {
                        case .overlay: OverlayPane(state: state, preview: preview)
                        case .quiet: QuietPane(state: state, quiet: quiet)
                        case .notify: NotifyPane(state: state, askNotifications: askNotifications)
                        case .look: LookPane(state: state, vault: vault)
                        case .agents: AgentsPane(state: state, monitor: monitor)
                        case .general: GeneralPane(state: state, updates: updates, checkForUpdates: checkForUpdates)
                        case .about: AboutPane(info: .current, updates: updates)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: 640)
                    Color.clear.frame(height: 1).id("end")
                    .frame(maxWidth: .infinity)
                }
                // Testing aid: `-settingsScrollTo shortcut` scrolls a card into view, for pictures of the lower half of a pane.
                // Any card title in lower case works (`feel`, `night sky`), and `end` scrolls to the bottom of the pane.
                .onAppear {
                    if let card = UserDefaults.standard.string(forKey: "settingsScrollTo") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { scroller.scrollTo(card, anchor: card == "end" ? .bottom : .center) }
                    }
                }
                }
            }
            .navigationTitle(pane.title)
        }
        .tint(.shade)
        .toggleStyle(.switch)
    }
}

// MARK: - Shared building blocks

struct Card<Content: View>: View {
    var title: String? = nil
    var caption: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    if let caption { Text(caption).font(.callout).foregroundStyle(.secondary) }
                }
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.separator.opacity(0.6)))
        .id(title?.lowercased() ?? "")
    }
}

/// One setting: its label on the left, its control on the right, so every control in a card ends on the same
/// trailing edge, and an optional footnote under both. The control's own label is hidden but stays for VoiceOver.
struct SettingRow<Label: View, Control: View, Note: View>: View {
    @ViewBuilder var label: Label
    @ViewBuilder var control: Control
    @ViewBuilder var note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: Footnote.spacing) {
            HStack(alignment: .center, spacing: 16) {
                label
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                control
                    .labelsHidden()
                    .fixedSize()
            }
            note
        }
    }
}

extension SettingRow where Label == Text, Note == Footnote? {
    init(_ title: String, footnote: String? = nil, @ViewBuilder control: () -> Control) {
        self.init(label: { Text(title) }, control: control, note: { footnote.map { Footnote($0) } })
    }
}

extension SettingRow where Label == Text {
    init(_ title: String, @ViewBuilder control: () -> Control, @ViewBuilder note: () -> Note) {
        self.init(label: { Text(title) }, control: control, note: note)
    }
}

/// The usual row: a switch on the right.
struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool
    var footnote: String? = nil

    init(_ title: String, isOn: Binding<Bool>, footnote: String? = nil) {
        self.title = title
        _isOn = isOn
        self.footnote = footnote
    }

    var body: some View {
        SettingRow(title, footnote: footnote) { Toggle(title, isOn: $isOn) }
    }
}

/// Explanatory text under a row: left-aligned, secondary, the same gap under every row.
struct Footnote: View {
    static let spacing: CGFloat = 4
    let text: String
    var color: Color? = nil

    init(_ text: String, color: Color? = nil) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(color.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.secondary))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A slider row: label and value on the left, the slider on the right with its two ends named under it.
struct SliderRow<Note: View>: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var low = "", high = ""
    /// How the value reads; a percentage by default (1.0 = 100%).
    var format: (Double) -> String = { "\(Int(($0 * 100).rounded()))%" }
    @ViewBuilder var note: Note

    @State private var editing = false

    var body: some View {
        SettingRow {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                Text(format(value))
                    .font(.callout.weight(.medium)).monospacedDigit()
                    .foregroundStyle(editing ? Color.shade : .secondary)
                    .fixedSize()
            }
        } control: {
            VStack(spacing: 1) {
                Slider(value: $value, in: range) { editing = $0 }
                    .overlay(alignment: .topLeading) {
                        // A bubble that rides above the knob while dragging.
                        GeometryReader { g in
                            let f = (value - range.lowerBound) / max(0.0001, range.upperBound - range.lowerBound)
                            Text(format(value))
                                .font(.caption.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Color.shade, in: Capsule())
                                .fixedSize()
                                .position(x: 10 + f * (g.size.width - 20), y: -16)
                                .opacity(editing ? 1 : 0)
                                .scaleEffect(editing ? 1 : 0.8, anchor: .bottom)
                                .animation(.easeOut(duration: 0.15), value: editing)
                        }
                        .allowsHitTesting(false)
                    }
                HStack {
                    Text(low)
                    Spacer()
                    Text(high)
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 240)
        } note: {
            note
        }
    }
}

extension SliderRow where Note == Footnote? {
    init(title: String, value: Binding<Double>, range: ClosedRange<Double>, low: String = "", high: String = "",
         format: @escaping (Double) -> String = { "\(Int(($0 * 100).rounded()))%" }, footnote: String? = nil) {
        self.init(title: title, value: value, range: range, low: low, high: high, format: format,
                  note: { footnote.map { Footnote($0) } })
    }
}

func seconds(_ v: Double) -> String {
    let s = Int(v.rounded())
    if s < 60 { return "\(s) s" }
    return s % 60 == 0 ? "\(s / 60) min" : "\(s / 60) min \(s % 60) s"
}

/// A live miniature of the overlay, with the agents running now, or sample ones when nothing is.
struct PreviewCard: View {
    let state: ShadeState
    let monitor: AgentMonitor
    let vault: VaultMonitor
    /// Off while the card cannot be seen; the picture then stands still.
    var runs = true
    var fullScreen: () -> Void

    var body: some View {
        let live = !monitor.sessions.isEmpty
        let sessions = live ? monitor.sessions : AgentMonitor.demoSessions()
        let screen = NSScreen.main?.frame.size ?? CGSize(width: 16, height: 10)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        SceneView(input: SceneInput(sessions: sessions, settings: state.settings,
                                    busySince: live ? monitor.busySince : Date().addingTimeInterval(-754),
                                    lastFinished: monitor.lastFinished, shownAt: nil,
                                    sky: state.settings.vaultStars ? vault.sky : nil, showHint: false),
                  paused: !runs, maxFPS: 20)
            .aspectRatio(screen.width / max(1, screen.height), contentMode: .fit)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.15)))
            .overlay(alignment: .topTrailing) {
                Text(live ? "LIVE" : "SAMPLE AGENTS")
                    .font(.caption2.weight(.semibold)).tracking(1.2)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(0.12), in: Capsule())
                    .padding(10)
            }
            .overlay(alignment: .bottomTrailing) {
                Button(action: fullScreen) { Image(systemName: "arrow.up.left.and.arrow.down.right") }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(10)
                    .help("Preview full screen")
            }
            // The shadow sits on a static shape: a shadow on the animating view itself is re-blurred every frame.
            .background(shape.fill(.black).shadow(color: .black.opacity(0.25), radius: 14, y: 6))
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Overlay

struct OverlayPane: View {
    @Bindable var state: ShadeState
    var preview: () -> Void

    /// The app saves it only once macOS accepts it; without the app (a snapshot) it is simply stored.
    private func setShortcut(_ new: Shortcut) {
        if let request = state.requestShortcut { request(new) } else { state.settings.shortcut = new }
    }

    private var returnKeys: String {
        let keys = state.settings.shortcut.display()
        return keys.isEmpty ? "Esc or the Return button" : "Esc, the Return button or \(keys)"
    }

    var body: some View {
        Card(title: "When it appears", caption: "Agentshade covers every screen while your agents work, so nothing gets clicked or typed by accident and passers-by see the brain, not your work.") {
            ToggleRow("When I step away while agents work", isOn: $state.settings.showWhenIdle)
            SliderRow(title: "Step away after", value: $state.settings.awayDelay, range: 15...600, low: "15 s", high: "10 min", format: seconds)
                .disabled(!state.settings.showWhenIdle)
            ToggleRow("As soon as an agent starts", isOn: $state.settings.showWhenAgentStarts)
            SliderRow(title: "Only for work that runs at least", value: $state.settings.minWork, range: 0...600,
                      low: "Any", high: "10 min", format: { $0 < 1 ? "Any length" : seconds($0) },
                      footnote: "A quick question to an agent then never brings the overlay up; a long build or research run does.")
            ToggleRow("Once I dismiss it, stay away until the agents finish", isOn: $state.settings.quietAfterDismiss,
                      footnote: "Pause it for an hour from the menu bar when you want to watch your agents work.")
        }

        Card(title: "Shortcut", caption: "Works from any app, and takes you back from the overlay too.") {
            SettingRow("Show or hide the overlay") {
                HStack(spacing: 6) {
                    ShortcutField(shortcut: state.settings.shortcut, onChange: setShortcut,
                                  onRecording: { state.recordingShortcut?($0) })
                        .frame(width: 150, height: 24)
                    Button { setShortcut(.none) } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.borderless).foregroundStyle(.secondary)
                        .help("Clear the shortcut")
                        .disabled(state.settings.shortcut.isNone)
                }
            } note: {
                if let warning = state.shortcutWarning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout).foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Footnote(state.settings.shortcut.isNone
                             ? "No shortcut: use Show Overlay Now in the menu bar. Click the field and press keys to choose one."
                             : "Click the field and press new keys, with ⌘, ⌃ or ⌥. Esc cancels, Delete clears it. "
                               + Shortcut.clashHint)
                }
            }
        }
        .id("shortcut")

        Card(title: "When the agents finish") {
            SettingRow("The overlay", footnote: state.settings.whenDone == .keep
                       ? "The brain calms down and the overlay says when the work finished, so you see it when you come back."
                       : "The overlay fades out a few seconds after the last agent finishes, unless you opened it yourself.") {
                Picker("When the agents finish", selection: $state.settings.whenDone) {
                    ForEach(WhenDone.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
        }

        Card(title: "Screens and coming back") {
            ToggleRow("Cover every display", isOn: $state.settings.everyDisplay)
            SettingRow("When I touch the mouse or keyboard", footnote: state.settings.interaction == .explore
                       ? "Hover and click sessions, harnesses, models, the core or a constellation to see what they are, copy details and jump to the app. \(returnKeys) takes you back. Other key presses go nowhere, so your agents never get stray input."
                       : "Moving the mouse, clicking, scrolling or any key brings you straight back. Key presses on the overlay go nowhere.") {
                Picker("When I touch the mouse or keyboard", selection: $state.settings.interaction) {
                    ForEach(Interaction.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            if state.settings.interaction == .explore {
                SettingRow("Return to work button") {
                    Picker("Return to work button", selection: $state.settings.returnCorner) {
                        ForEach(ReturnCorner.allCases) { Text($0.label).tag($0) }
                    }
                }
            }
            SettingRow("See it on the whole screen") {
                Button("Preview Full Screen", systemImage: "play.fill", action: preview)
            }
        }
    }
}

// MARK: - Quiet times

struct QuietPane: View {
    @Bindable var state: ShadeState
    let quiet: QuietDetector
    @State private var calendarOK = false
    @State private var now: String?

    var body: some View {
        Card(title: "Right now") {
            HStack(spacing: 12) {
                Image(systemName: now == nil ? "checkmark.circle.fill" : "moon.zzz.fill")
                    .font(.title2).foregroundStyle(now == nil ? Color.green : Color.shade)
                Text(now ?? "Nothing is keeping the overlay away.")
                Spacer()
            }
        }
        .task {
            calendarOK = quiet.calendarAccess
            while !Task.isCancelled {
                now = quiet.reason(state.settings)
                try? await Task.sleep(for: .seconds(2))
            }
        }

        Card(title: "Never appear by itself", caption: "During these moments the overlay stays away on its own. The shortcut and the menu still show it when you ask.") {
            ToggleRow("While I'm on a call (microphone or camera in use)", isOn: $state.settings.quietCalls)
            ToggleRow("While an app plays video or presents", isOn: $state.settings.quietDisplayAwake,
                      footnote: "Counts apps that keep the display awake, like video players, call apps and Keynote. Agent apps and background tools are ignored.")
            SettingRow("During calendar meetings") {
                Toggle("During calendar meetings", isOn: Binding(get: { state.settings.quietMeetings }, set: { on in
                    state.settings.quietMeetings = on
                    if on && !quiet.calendarAccess { quiet.requestCalendar { calendarOK = $0 } }
                }))
            } note: {
                if state.settings.quietMeetings && calendarOK {
                    Footnote("Events marked Free and all-day events don't count.")
                }
            }
            if state.settings.quietMeetings && !calendarOK {
                SettingRow {
                    Footnote("Agentshade needs access to your calendars. Nothing leaves your Mac.", color: .orange)
                } control: {
                    HStack {
                        Button("Allow…") { quiet.requestCalendar { calendarOK = $0 } }
                        Button("Open Privacy Settings") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                        }
                    }
                } note: {
                    EmptyView()
                }
            }
        }

        Card(title: "Quiet hours") {
            ToggleRow("Never appear by itself between", isOn: $state.settings.quietHours)
            SettingRow("From") {
                HStack {
                    DatePicker("From", selection: timeBinding(\.quietFrom), displayedComponents: .hourAndMinute)
                    Text("to").foregroundStyle(.secondary)
                    DatePicker("to", selection: timeBinding(\.quietTo), displayedComponents: .hourAndMinute)
                        // The stepper draws 2 pt past the picker's frame; this keeps it on the card's trailing edge.
                        .padding(.trailing, 2)
                }
            }
            .disabled(!state.settings.quietHours)
        }
    }

    private func timeBinding(_ key: WritableKeyPath<ShadeSettings, Int>) -> Binding<Date> {
        Binding(get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(state.settings[keyPath: key]) * 60) },
                set: { d in
                    let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                    state.settings[keyPath: key] = c.hour! * 60 + c.minute!
                })
    }
}

// MARK: - Notifications

struct NotifyPane: View {
    @Bindable var state: ShadeState
    var askNotifications: () -> Void

    var body: some View {
        Card(title: "When agents finish", caption: "A macOS notification, so you know when to come back.") {
            SettingRow("Notify", footnote: state.settings.notify == .each
                       ? "One notification per session as it stops. An agent that ends its turn is done; one that falls silent may be waiting for your answer."
                       : state.settings.notify == .all ? "One notification once the last agent stops, listing what finished." : "No notifications.") {
                Picker("Notify", selection: Binding(get: { state.settings.notify }, set: { mode in
                    state.settings.notify = mode
                    if mode != .off { askNotifications() }
                })) {
                    ForEach(NotifyMode.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            ToggleRow("Play a chime", isOn: $state.settings.chime)
            ToggleRow("Only when I'm away from the Mac", isOn: $state.settings.notifyOnlyAway,
                      footnote: "Runs shorter than 15 seconds, or shorter than the minimum set under Overlay, are never announced.")
            SettingRow("Banners, sounds and Focus in macOS") {
                Button("Notification Settings…") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)
                }
            }
        }
    }
}

// MARK: - Look

struct LookPane: View {
    @Bindable var state: ShadeState
    let vault: VaultMonitor

    var body: some View {
        Card(title: "Theme", caption: "The same map of your agents, in a different world. Each theme brings its own colours, light, particles, paths and lettering.") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 14) {
                ForEach(ThemeID.allCases) { id in
                    ThemeCard(id: id, selected: state.settings.theme == id, settings: state.settings) {
                        state.settings.theme = id
                    }
                }
            }
        }

        Card(title: "Night sky", caption: "Every note in your vault becomes a star. Each folder is a constellation joined by the links between its notes; the biggest folder, like a log, becomes a Milky Way from oldest to newest. Notes written in the last quarter hour flare up. Only folder names are shown, never note titles.") {
            SettingRow("Stars") {
                Picker("Stars", selection: $state.settings.vaultStars) {
                    Label("Notes from a vault", systemImage: "sparkles").tag(true)
                    Label("Decorative", systemImage: "star").tag(false)
                }
                .pickerStyle(.segmented)
            }
            if state.settings.vaultStars {
                SettingRow {
                    HStack(spacing: 12) {
                        Image(systemName: "books.vertical.fill").font(.title2).foregroundStyle(Color.shade)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(vault.sky?.name ?? "No vault chosen").font(.body.weight(.medium))
                            Text(vault.sky.map { "\($0.total.formatted()) notes · \($0.groups.count) constellations · \($0.lines.count) links" }
                                 ?? "Choose a folder of Markdown notes, such as an Obsidian vault.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } control: {
                    HStack {
                        Button("Choose…", action: chooseVault)
                        if state.settings.vaultPath != nil {
                            Button("Use LeftBrain") { state.settings.vaultPath = nil }.disabled(VaultMonitor.defaultPath == nil)
                        }
                    }
                } note: {
                    EmptyView()
                }
            }
        }

        Card(title: "Backdrop") {
            SettingRow("Behind the map") {
                Picker("Backdrop", selection: $state.settings.backdrop) {
                    Label("Deep space", systemImage: "moon.stars.fill").tag(Backdrop.space)
                    Label("Frosted glass", systemImage: "square.on.square.squareshape.controlhandles").tag(Backdrop.frosted)
                }
                .pickerStyle(.segmented)
            }
            if state.settings.backdrop == .frosted {
                SliderRow(title: "Darkness", value: $state.settings.veil, range: 0.3...1, low: "Glassy", high: "Dark",
                          footnote: "Frosted glass blurs your windows behind the scene. Shapes stay faintly visible; use Deep space to hide them completely.")
            }
        }

        Card(title: "Feel") {
            SliderRow(title: "Rotation", value: $state.settings.rotation, range: 0...3, low: "Still", high: "Brisk")
            SliderRow(title: "Glow", value: $state.settings.glow, range: 0.3...1.6, low: "Soft", high: "Blazing")
            SliderRow(title: "Particles", value: $state.settings.particles, range: 0...1.5, low: "None", high: "Dense")
            SliderRow(title: "Film grain", value: $state.settings.grain, range: 0...1, low: "Clean", high: "Grainy")
        }

        Card(title: "Details") {
            ToggleRow("Names on the rings", isOn: $state.settings.showLabels)
            ToggleRow("What each session is doing", isOn: $state.settings.showActivity)
                .disabled(!state.settings.showLabels)
            ToggleRow("Clock and date", isOn: $state.settings.showClock)
            ToggleRow("Legend explaining the shapes", isOn: $state.settings.showLegend)
            TextStyleCard(state: state)
            SettingRow("Frame rate", footnote: "The overlay only draws while it is on screen, and stops when the display sleeps.") {
                Picker("Frame rate", selection: $state.settings.frameRate) {
                    ForEach(FrameRate.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

/// A still of the overlay in one theme, with sample agents.
struct ThemeCard: View {
    let id: ThemeID
    let selected: Bool
    let settings: ShadeSettings
    var pick: () -> Void

    var body: some View {
        var s = settings
        s.theme = id
        s.showLegend = false
        s.showClock = false
        return Button(action: pick) {
            VStack(alignment: .leading, spacing: 6) {
                SceneView(input: SceneInput(sessions: AgentMonitor.demoSessions(), settings: s, busySince: nil, lastFinished: nil,
                                            shownAt: nil, showHint: false),
                          fixedDate: Date(timeIntervalSinceReferenceDate: 815_000_000))
                    .frame(height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(selected ? Color.shade : .white.opacity(0.12), lineWidth: selected ? 2.5 : 1))
                Text(id.theme.name).font(.callout.weight(selected ? .semibold : .regular))
                Text(id.theme.tagline).font(.caption).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Readable text, a script that hides it in plain sight, or any installed font (Aurebesh, Tengwar, pIqaD…).
struct TextStyleCard: View {
    @Bindable var state: ShadeState
    @State private var families = NSFontManager.shared.availableFontFamilies

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingRow("Text") {
                Picker("Text", selection: $state.settings.textStyle) {
                    ForEach(TextStyle.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            if state.settings.textStyle == .font {
                SettingRow("Font", footnote: "Install a fictional script in Font Book, then pick it here: Aurebesh (Star Wars), Tengwar Annatar (Elvish), Cirth Erebor (Dwarvish runes), pIqaD (Klingon), or a sci-fi face like Orbitron or Audiowide. Fonts that map their glyphs onto ordinary letters work best.") {
                    HStack {
                        Picker("Font", selection: $state.settings.scriptFont) {
                            Text("Choose a font").tag("")
                            ForEach(families, id: \.self) { Text($0).tag($0) }
                        }
                        Button("Font Book", systemImage: "textformat") {
                            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Font Book.app"))
                        }
                        Button("Refresh", systemImage: "arrow.clockwise") { families = NSFontManager.shared.availableFontFamilies }
                            .labelStyle(.iconOnly)
                    }
                }
            }
            // A sample in the chosen style, the way the overlay will write it.
            let style = state.settings.textStyle
            let sample = style.write("AGENTS AT WORK  ·  agentshade  ·  Claude Code")
            Text(sample)
                .font(style == .font && !state.settings.scriptFont.isEmpty ? .custom(state.settings.scriptFont, size: 17) : .system(size: 15, weight: .medium))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(Color(hex: "0A0D18"), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            Footnote("Anything but Readable hides project, harness and model names from anyone glancing at your screen. The clock, legend and the way back stay readable.")
                .padding(.top, -12 + Footnote.spacing)
        }
    }
}

extension LookPane {
    private func chooseVault() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "Use as Night Sky"
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        state.settings.vaultPath = url.path
    }
}

// MARK: - Agents

struct AgentsPane: View {
    @Bindable var state: ShadeState
    let monitor: AgentMonitor
    @State private var editing: CustomHarness?

    var body: some View {
        Card(title: "Harnesses", caption: "Agentshade reads the transcripts each harness writes while it works. A transcript that is still growing, and whose turn has not ended, means an agent at work.") {
            ForEach(monitor.harnesses.listed) { h in
                row(.builtIn(h), isOn: enabled(h)) { EmptyView() } note: { EmptyView() }
            }
        }

        Card(title: "Your own harnesses", caption: "For a harness that is not listed above, but writes its transcripts in a format Agentshade can read.") {
            ForEach($state.settings.customHarnesses) { $h in
                row(.custom(h), isOn: $h.isOn) {
                    Button("Edit…") { editing = h }
                } note: {
                    if let problem = HarnessProblem.folder(h.folder) { Footnote(problem.message, color: .orange) }
                }
            }
            SettingRow(state.settings.customHarnesses.isEmpty ? "None yet" : "Another one?") {
                Button("Add Harness…") { editing = CustomHarness() }
            }
        }
        .sheet(item: $editing) { h in
            CustomHarnessSheet(harness: h, harnesses: $state.settings.customHarnesses)
        }
        .onAppear {
            // Testing aid: `-settingsSheet harness` opens the sheet, on the first harness of your own if there is one.
            if UserDefaults.standard.string(forKey: "settingsSheet") == "harness" {
                editing = state.settings.customHarnesses.first ?? CustomHarness()
            }
        }

        Card(title: "New harnesses") {
            SettingRow("Installed another harness?", footnote: monitor.harnesses.result
                       ?? "Cursor, opencode, Mistral Vibe and Aider join the list once they have run on this Mac.") {
                Button("Check for Harnesses") { monitor.harnesses.check() }
            }
        }

        Card(title: "Sessions now", caption: "Everything seen in the last ten minutes. Finished sessions fade from the outer ring.") {
            let list = monitor.sessions
            if list.isEmpty {
                Text("No sessions yet. Start an agent, or turn on sample agents below.").foregroundStyle(.secondary)
            }
            ForEach(list) { s in
                HStack(spacing: 10) {
                    Circle().fill(s.working ? s.model.color : .gray.opacity(0.5)).frame(width: 9, height: 9)
                        .shadow(color: s.working ? s.model.color : .clear, radius: 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(s.title).lineLimit(1)
                        Text("\(s.harness.name) · \(s.modelName.isEmpty ? s.model.name : s.modelName)")
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(s.working ? (s.activity ?? "thinking") : "done")
                            .font(.callout).foregroundStyle(s.working ? .primary : .secondary)
                        Text(s.lastWrite, format: .relative(presentation: .numeric)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }

        Card(title: "Detection") {
            SliderRow(title: "A quiet agent still counts as working for", value: $state.settings.silence, range: 30...300,
                      low: "30 s", high: "5 min", format: seconds,
                      footnote: "Long builds or tests can keep an agent silent mid-turn. Agents that end their turn count as done at once.")
            ToggleRow("Sample agents", isOn: $state.settings.demo,
                      footnote: "Adds a handful of made-up sessions, handy to show the overlay off.")
        }
    }

    private func row(_ h: AnyHarness, isOn: Binding<Bool>, @ViewBuilder edit: () -> some View, @ViewBuilder note: () -> some View) -> some View {
        let count = monitor.sessions.filter { $0.harness == h && $0.working }.count
        let edit = edit(), note = note()
        return SettingRow {
            HStack(spacing: 12) {
                Image(systemName: h.symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background((count > 0 ? Color.shade : Color.gray.opacity(0.6)).gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(h.name)
                    Text(h.source).font(.caption).foregroundStyle(.secondary).monospaced()
                }
            }
        } control: {
            HStack(spacing: 12) {
                if count > 0 {
                    Text("\(count) working").font(.callout.weight(.medium)).foregroundStyle(Color.shade)
                }
                edit
                Toggle(h.name, isOn: isOn)
            }
        } note: {
            note
        }
        .padding(.vertical, 2)
    }

    private func enabled(_ h: Harness) -> Binding<Bool> {
        Binding(get: { !state.settings.disabledHarnesses.contains(h) }, set: { on in
            state.settings.disabledHarnesses.removeAll { $0 == h }
            if !on { state.settings.disabledHarnesses.append(h) }
        })
    }
}

/// Adds, changes or removes a harness of your own. Nothing is saved until the folder really holds transcripts in the chosen format.
struct CustomHarnessSheet: View {
    @State var harness: CustomHarness
    @Binding var harnesses: [CustomHarness]
    @State private var problem: HarnessProblem?
    @Environment(\.dismiss) private var dismiss

    private var isNew: Bool { !harnesses.contains { $0.id == harness.id } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(isNew ? "Add a Harness" : "Edit Harness").font(.headline)
            SettingRow("Name") {
                TextField("Name", text: $harness.name, prompt: Text("My harness")).textFieldStyle(.roundedBorder).frame(width: 220)
            }
            SettingRow("Symbol") {
                Picker("Symbol", selection: $harness.symbol) {
                    ForEach(HarnessSymbol.allCases) { Label($0.name, systemImage: $0.rawValue).labelStyle(.titleAndIcon).tag($0) }
                }
            }
            SettingRow("Transcript folder", footnote: harness.folder.isEmpty ? "The folder the harness writes its transcripts in."
                       : (harness.folder as NSString).abbreviatingWithTildeInPath) {
                Button("Choose…", action: chooseFolder)
            }
            SettingRow("Format") {
                Picker("Format", selection: $harness.format) {
                    ForEach(HarnessFormat.allCases) { Text($0.name).tag($0) }
                }
            }
            if let problem {
                Label(problem.message, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                if !isNew {
                    Button("Remove", role: .destructive) {
                        harnesses.removeAll { $0.id == harness.id }
                        dismiss()
                    }
                }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(isNew ? "Add" : "Save", action: save).keyboardShortcut(.defaultAction)
            }
            .padding(.top, 4)
        }
        .padding(20)
        .frame(width: 460)
        .onChange(of: harness) { problem = nil }
    }

    private func save() {
        problem = harnesses.save(harness)
        if problem == nil { dismiss() }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.showsHiddenFiles = true   // most harnesses write in a hidden folder
        panel.prompt = "Choose"
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        harness.folder = url.path
    }
}

// MARK: - General

struct GeneralPane: View {
    @Bindable var state: ShadeState
    let updates: UpdateChecker
    var checkForUpdates: () -> Void
    @State private var loginEnabled = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?
    @State private var confirmReset = false

    var body: some View {
        Card(title: "Startup and menu bar") {
            SettingRow("Open at login") {
                Toggle("Open at login", isOn: Binding(get: { loginEnabled }, set: setLogin))
            } note: {
                if let loginError { Footnote(loginError, color: .red) }
            }
            ToggleRow("Show icon in the menu bar", isOn: $state.settings.showMenuIcon,
                      footnote: state.settings.showMenuIcon ? nil : "To get back here, open Agentshade again from your Applications folder.")
        }

        Card(title: "Updates") {
            ToggleRow("Check for updates automatically", isOn: $state.settings.checkForUpdates,
                      footnote: "Off unless you turn it on. Once a day, Agentshade asks GitHub for the number of the latest release and tells you when a newer one is out. It sends nothing else and installs nothing. Check Now works either way.")
            SettingRow("Check for a newer release") {
                Button("Check Now", action: checkForUpdates).disabled(updates.isChecking)
            }
        }

        Card {
            SettingRow {
                Text("\(AboutInfo.current.name) \(AboutInfo.current.version)").foregroundStyle(.secondary)
            } control: {
                Button("Reset All Settings…", role: .destructive) { confirmReset = true }
            } note: {
                EmptyView()
            }
        }
        .confirmationDialog("Reset every setting to the defaults?", isPresented: $confirmReset) {
            Button("Reset", role: .destructive) { state.settings = ShadeSettings() }
        }
    }

    private func setLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = "\(error.localizedDescription) Move Agentshade to your Applications folder and try again."
        }
        loginEnabled = SMAppService.mainApp.status == .enabled
    }
}

struct AboutPane: View {
    let info: AboutInfo
    let updates: UpdateChecker

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: info.icon)
                .resizable().frame(width: 96, height: 96)
            Text(info.name).font(.title.weight(.semibold))
            Text(info.versionLine).font(.callout).foregroundStyle(.secondary).monospacedDigit()
            Text(AboutInfo.tagline)
                .multilineTextAlignment(.center).padding(.top, 6)
        }
        .frame(maxWidth: .infinity)

        if let release = updates.available, let title = updates.menuTitle {
            Card {
                SettingRow {
                    Label(title, systemImage: "arrow.down.circle")
                } control: {
                    Button("View Release") { NSWorkspace.shared.open(release.url) }
                } note: {
                    EmptyView()
                }
            }
        }

        Card {
            HStack(spacing: 4) {
                Text(AboutInfo.signaturePrefix)
                Link(AboutInfo.designer.title, destination: AboutInfo.designer.url)
            }
            .font(.headline)
            Text(info.copyright).foregroundStyle(.secondary)
        }

        Card(title: "Licence") {
            Text(AboutInfo.licence).font(.callout)
            Link(AboutInfo.licenceLink.display, destination: AboutInfo.licenceLink.url).font(.callout)
        }

        Card(title: "Links") {
            ForEach([AboutInfo.designer, AboutInfo.source], id: \.url) { link in
                SettingRow(link == AboutInfo.designer ? "Website" : link.title) {
                    Link(link.display, destination: link.url)
                }
            }
            SettingRow("Feedback") {
                Link("Report a bug", destination: Feedback.bugReportURL(for: info))
            }
        }
    }
}
