import AppKit
import SwiftUI

/// The overlay as shown on screen: the scene, and in Explore mode hover, click and a detail panel.
struct OverlayRoot: View {
    let state: ShadeState
    let monitor: AgentMonitor
    let vault: VaultMonitor
    /// Closes the overlay; actions in the panel call it before taking you somewhere.
    var leave: () -> Void

    @State private var memory = SceneMemory()
    @State private var hover: String?
    let model: ExploreModel

    init(state: ShadeState, monitor: AgentMonitor, vault: VaultMonitor, selection: String? = nil, focus: String? = nil,
         model: ExploreModel? = nil, leave: @escaping () -> Void) {
        self.state = state; self.monitor = monitor; self.vault = vault; self.leave = leave
        self.model = model ?? ExploreModel()
        if selection != nil || focus != nil {
            self.model.focus.current = focus ?? selection
            self.model.focus.selected = selection
            self.model.keyboard = focus != nil
        }
    }

    private var selection: String? { model.focus.selected }
    private var targets: [ExploreTarget] {
        ExploreTargets.make(sessions: monitor.sessions, disabledHarnesses: state.settings.disabledHarnesses, groups: sky?.groups ?? [])
    }

    private var explore: Bool { state.settings.interaction == .explore }
    private var corner: ReturnCorner { state.settings.returnCorner }
    private var sky: Sky? { state.settings.vaultStars ? vault.sky : nil }

    var body: some View {
        let keys = state.settings.shortcut.display()
        let input = SceneInput(sessions: monitor.sessions, settings: state.settings, busySince: monitor.busySince,
                               lastFinished: monitor.lastFinished, shownAt: state.shownAt, sky: sky,
                               selection: selection, hover: hover,
                               focus: explore && model.keyboard ? model.focus.current : nil,
                               returnCorner: explore ? corner : nil,
                               hint: explore ? "Click anything, or Tab and arrows then Return, to explore  ·  Esc\(keys.isEmpty ? "" : " or " + keys) to return" : "Move the mouse, click or press Esc to return")
        let targets = self.targets
        ZStack(alignment: .topTrailing) {
            SceneView(input: input, memory: memory)
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    guard explore else { return }
                    switch phase {
                    case .active(let p):
                        let id = memory.hit(p)
                        if id != hover { hover = id }
                        (id == nil ? NSCursor.arrow : NSCursor.pointingHand).set()
                    case .ended:
                        hover = nil
                    }
                }
                .onTapGesture { p in
                    guard explore else { return }
                    let id = memory.hit(p)
                    withAnimation(.easeOut(duration: 0.25)) { model.focus.click(id) }
                }
                .accessibilityChildren {
                    if explore {
                        ForEach(targets) { t in
                            Button(t.label) { withAnimation(.easeOut(duration: 0.25)) { model.focus.click(t.id) } }
                                .accessibilityValue(t.value)
                                .accessibilityAddTraits(t.id == model.focus.current ? .isSelected : [])
                        }
                    }
                }
                .onChange(of: targets, initial: true) { _, new in model.focus.setTargets(new) }

            if explore {
                Button(action: leave) {
                    HStack(spacing: 8) {
                        Text("Return to work")
                        Text("esc").font(.system(size: 10, weight: .semibold)).padding(.horizontal, 5).padding(.vertical, 1)
                            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.white.opacity(0.35)))
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.white.opacity(0.08), in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.15)))
                }
                .buttonStyle(.plain)
                .padding(.vertical, ReturnCorner.edgeMargin).padding(.horizontal, ReturnCorner.sideMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: corner.alignment)
            }

            if explore, let selection {
                GeometryReader { screen in
                    DetailPanel(id: selection, monitor: monitor, sky: sky, settings: state.settings,
                                select: { id in withAnimation(.easeOut(duration: 0.25)) { model.focus.current = id; model.focus.selected = id } },
                                close: { withAnimation(.easeOut(duration: 0.2)) { model.focus.selected = nil } },
                                leave: leave)
                        .frame(width: 360)
                        .alignmentGuide(.top) { -corner.panelTop(height: $0.height, screen: screen.size.height) }
                        .frame(maxHeight: .infinity, alignment: .top)
                }
                    .frame(width: 360)
                    .padding(.trailing, 40)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }
}

/// What you clicked, in words you can select and copy, with a way to go there.
struct DetailPanel: View {
    let id: String
    let monitor: AgentMonitor
    let sky: Sky?
    let settings: ShadeSettings
    var select: (String?) -> Void
    var close: () -> Void
    var leave: () -> Void

    private var kind: String { String(id.split(separator: ":", maxSplits: 1).first ?? "") }
    private var key: String { id.split(separator: ":", maxSplits: 1).dropFirst().first.map(String.init) ?? "" }
    private func w(_ text: String) -> String { settings.textStyle.write(text) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                content.header
                Spacer()
                Button(action: close) { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)) }
                    .buttonStyle(.plain).accessibilityLabel("Close details").foregroundStyle(.white.opacity(0.6))
            }
            content.body
        }
        .textSelection(.enabled)
        .foregroundStyle(.white)
        .padding(20)
        // Flattens the texts before the shadow below. Without it, macOS 15 leaves one or two of them undrawn at Retina (B-047).
        .compositingGroup()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .background(Color(hex: "0A0D18").opacity(0.55), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.5), radius: 30, y: 10)
    }

    private var content: (header: AnyView, body: AnyView) {
        switch kind {
        case "session":
            if let s = monitor.sessions.first(where: { $0.id == key }) { return session(s) }
        case "harness":
            if let h = Harness(rawValue: key).map(AnyHarness.builtIn) ?? monitor.sessions.first(where: { $0.harness.id == key })?.harness { return harness(h) }
        case "model":
            if let m = ModelFamily(rawValue: key) { return model(m) }
        case "group":
            if let sky, let i = Int(key), i < sky.groups.count { return group(sky.groups[i], sky) }
        case "core":
            return core()
        default: break
        }
        return (AnyView(Text("Gone").font(.headline)), AnyView(Text("This one has left the rings.").foregroundStyle(.secondary)))
    }

    // MARK: Pieces

    private func header(_ kicker: String, _ title: String, _ tint: Color) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 3) {
            Text(kicker.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundStyle(tint)
            Text(w(title)).font(.system(size: 20, weight: .semibold)).lineLimit(2)
        })
    }

    private func fact(_ label: String, _ value: String, mono: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 11)).foregroundStyle(.white.opacity(0.5)).frame(width: 82, alignment: .leading)
            Text(value).font(mono ? .system(size: 11, design: .monospaced) : .system(size: 12.5)).foregroundStyle(.white.opacity(0.9))
                .lineLimit(3).truncationMode(.middle)
            Spacer(minLength: 0)
        }
    }

    private func action(_ title: String, _ symbol: String, _ run: @escaping () -> Void) -> some View {
        Button { leave(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: run) } label: {
            Label(title, systemImage: symbol).font(.system(size: 12, weight: .medium))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func row(_ s: AgentSession) -> some View {
        Button { select("session:\(s.id)") } label: {
            HStack(spacing: 10) {
                Circle().fill(s.working ? s.model.color : .gray.opacity(0.5)).frame(width: 7, height: 7)
                VStack(alignment: .leading, spacing: 1) {
                    Text(w(s.title)).font(.system(size: 12.5, weight: .medium)).lineLimit(1)
                    Text(w(status(s))).font(.system(size: 11)).foregroundStyle(.white.opacity(0.5)).lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.35))
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func status(_ s: AgentSession) -> String {
        if s.working { return s.activity ?? "thinking" }
        return s.ended ? "done" : "quiet, may be waiting for you"
    }

    private func since(_ d: Date?) -> String {
        guard let d else { return "–" }
        let m = Int(Date().timeIntervalSince(d) / 60)
        return m < 1 ? "under a minute" : m < 60 ? "\(m) min" : "\(m / 60) h \(m % 60) min"
    }

    // MARK: Kinds

    private func session(_ s: AgentSession) -> (AnyView, AnyView) {
        (header("Session", s.title, s.model.color), AnyView(VStack(alignment: .leading, spacing: 8) {
            fact("Status", w(status(s)))
            fact("Harness", w(s.harness.name))
            fact("Model", w(s.modelName.isEmpty ? s.model.name : s.modelName))
            if s.working { fact("Working for", since(monitor.workingSince[s.id])) }
            fact("Last write", s.lastWrite.formatted(date: .omitted, time: .standard))
            if let cwd = s.cwd { fact("Folder", cwd, mono: true) }
            Divider().overlay(.white.opacity(0.1)).padding(.vertical, 4)
            TokenSection(usage: s.tokens, tint: s.model.color)
            Divider().overlay(.white.opacity(0.1)).padding(.vertical, 4)
            if let app = AppLink.app(for: s.harness) { action("Open \(app)", "arrow.up.forward.app") { AppLink.open(app) } }
            if let cwd = s.cwd { action("Show Folder in Finder", "folder") { NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: cwd) } }
            if !s.id.hasPrefix("demo-") {
                action("Show Transcript in Finder", "doc.text") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: s.transcript)]) }
            }
        }))
    }

    private func harness(_ h: AnyHarness) -> (AnyView, AnyView) {
        let mine = monitor.sessions.filter { $0.harness == h }
        let working = mine.filter(\.working).count
        return (header("Harness", h.name, .shadeCyan), AnyView(VStack(alignment: .leading, spacing: 8) {
            fact("Working", "\(working) of \(mine.count) \(mine.count == 1 ? "session" : "sessions")")
            fact("Reads", h.source, mono: true)
            if !mine.isEmpty { Divider().overlay(.white.opacity(0.1)) }
            ForEach(mine) { row($0) }
            if let app = AppLink.app(for: h) {
                Divider().overlay(.white.opacity(0.1)).padding(.vertical, 4)
                action("Open \(app)", "arrow.up.forward.app") { AppLink.open(app) }
            }
        }))
    }

    private func model(_ m: ModelFamily) -> (AnyView, AnyView) {
        let mine = monitor.sessions.filter { $0.model == m }
        let names = Set(mine.map(\.modelName).filter { !$0.isEmpty }).sorted()
        return (header("Model", m.name, m.color), AnyView(VStack(alignment: .leading, spacing: 8) {
            fact("Working", "\(mine.filter(\.working).count) \(mine.filter(\.working).count == 1 ? "session" : "sessions")")
            if !names.isEmpty { fact("Versions", w(names.joined(separator: ", ")), mono: true) }
            fact("Through", w(Set(mine.map(\.harness.name)).sorted().joined(separator: ", ")).isEmpty ? "–" : w(Set(mine.map(\.harness.name)).sorted().joined(separator: ", ")))
            if !mine.isEmpty { Divider().overlay(.white.opacity(0.1)) }
            ForEach(mine) { row($0) }
        }))
    }

    private func group(_ g: Sky.Group, _ sky: Sky) -> (AnyView, AnyView) {
        (header(g.band ? "Milky Way in \(sky.name)" : "Constellation in \(sky.name)", g.name.capitalized, Color(hex: g.hex)),
         AnyView(VStack(alignment: .leading, spacing: 8) {
            fact("Notes", g.count.formatted())
            fact("Newest", g.newest.formatted(.relative(presentation: .named)))
            fact("Folder", g.path, mono: true)
            Text(g.band ? "Each star is a note, oldest at the lower left, newest at the upper right." :
                    "Each star is a note; lines are links between them. Newer notes sit nearer the middle.")
                .font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.55))
            Divider().overlay(.white.opacity(0.1)).padding(.vertical, 4)
            action("Show in Finder", "folder") { NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: g.path) }
            action("Open \(sky.name) in Obsidian", "books.vertical") {
                let name = sky.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? sky.name
                if let url = URL(string: "obsidian://open?vault=\(name)") { NSWorkspace.shared.open(url) }
            }
        }))
    }

    private func core() -> (AnyView, AnyView) {
        let working = monitor.working
        return (header("The core", "Shared intelligence", .white), AnyView(VStack(alignment: .leading, spacing: 8) {
            Text("Every model that is at work feeds the core; its colour is the mix of their colours, and its stars flare faster the more agents work.")
                .font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.6))
            fact("Sessions", "\(working.count) working, \(monitor.sessions.count) in the last 10 min")
            fact("Harnesses", "\(Set(working.map(\.harness)).count) busy")
            fact("Models", w(Set(working.map(\.model.name)).sorted().joined(separator: ", ")).isEmpty ? "–" : w(Set(working.map(\.model.name)).sorted().joined(separator: ", ")))
            if let since = monitor.busySince { fact("Busy for", self.since(since)) }
            if !working.isEmpty { Divider().overlay(.white.opacity(0.1)) }
            ForEach(working) { row($0) }
        }))
    }
}

/// The desktop app behind each harness, to bring it forward.
enum AppLink {
    static func app(for harness: AnyHarness) -> String? {
        guard case .builtIn(let h) = harness else { return nil }
        return switch h {
        case .claudeCode: "Claude"
        case .codex: "Codex"
        case .craftAgents: "Craft Agents"
        case .antigravity: "Antigravity"
        case .yab: "Yab"
        case .geminiCLI, .agentSDK, .cursor, .opencode, .mistralVibe, .aider: nil
        }
    }

    static func open(_ name: String) {
        if let running = NSWorkspace.shared.runningApplications.first(where: { $0.localizedName == name }) {
            running.activate()
            return
        }
        for dir in ["/Applications", NSHomeDirectory() + "/Applications"] {
            let url = URL(fileURLWithPath: "\(dir)/\(name).app")
            if FileManager.default.fileExists(atPath: url.path) { NSWorkspace.shared.openApplication(at: url, configuration: .init()); return }
        }
    }
}
