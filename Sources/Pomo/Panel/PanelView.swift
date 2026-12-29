import PomoKit
import SwiftUI

/// What the panel's buttons do.
struct PanelActions {
    var start: () -> Void = {}
    var pause: () -> Void = {}
    var resume: () -> Void = {}
    var endEarly: () -> Void = {}
    var skipBreak: () -> Void = {}
    var stopBreak: () -> Void = {}
    var setFocusMinutes: (Int) -> Void = { _ in }
    var selectSetup: (UUID) -> Void = { _ in }
    var openSettings: () -> Void = {}
    var quit: () -> Void = {}
}

/// The live panel. The hands need a fresh time every second, and only while somebody is looking.
struct PanelView: View {
    let coordinator: Coordinator
    let actions: PanelActions

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            PanelContent(
                engine: coordinator.engine, preferences: coordinator.preferences,
                now: coordinator.wallClock.now(), actions: actions
            )
        }
    }
}

struct PanelContent: View {
    let engine: FocusEngine
    let preferences: Preferences
    let now: Date
    let actions: PanelActions
    var clock = ClockText()
    var dial = Dial()

    private var setup: Setup {
        preferences.current
    }

    private var words: PanelText {
        engine.panelText(setup, now: now, clock: clock)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 17)
                .frame(height: 34, alignment: .top)
            DialView(
                face: engine.face(setup, now: now), dial: dial, clock: clock,
                onDrag: actions.setFocusMinutes
            )
            Text(words.big)
                .font(Mono.extraLight(29)).tracking(-1.3)
                .foregroundStyle(Palette.bigText)
                .frame(height: 34)
            Text(words.small)
                .font(Mono.regular(12))
                .foregroundStyle(Palette.smallText)
                .lineLimit(1)
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 4)
            Spacer(minLength: 0)
            AppsRow(
                words: words.apps,
                setup: setup,
                isOpenToAll: !showsApps,
                isInvitation: engine.stage == .ready && setup.apps.isEmpty,
                choose: actions.openSettings
            )
            .padding(.bottom, 14)
            buttons
        }
        .padding(.bottom, 18)
        .frame(width: Metrics.panel.width, height: Metrics.panel.height)
        .background(LinearGradient(colors: Palette.panel, startPoint: .top, endPoint: .bottom))
        .clipShape(.rect(cornerRadius: Metrics.panelRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.panelRadius, style: .continuous)
                .strokeBorder(Palette.panelEdge)
        )
        .environment(\.colorScheme, .dark)
    }

    private var showsApps: Bool {
        switch engine.stage {
        case .ready, .focusing: true
        case .paused, .resting: false
        }
    }

    // MARK: - Corners

    private var header: some View {
        HStack(spacing: 10) {
            if engine.stage == .ready {
                setupMenu
            } else {
                Text(words.title).lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(words.rounds)
                .accessibilityLabel("round \(words.rounds.replacing("/", with: " of "))")
            Menu {
                Button("settings…", action: actions.openSettings)
                Button("quit pomo", action: actions.quit)
            } label: {
                Text(verbatim: "⋯").foregroundStyle(Palette.smallText)
            }
            .cornerMenu()
            .accessibilityLabel("more")
        }
        .font(Mono.medium(13))
        .foregroundStyle(Palette.text)
        .frame(height: 16)
    }

    private var setupMenu: some View {
        Menu {
            Picker("setup", selection: Binding(get: { setup.id }, set: actions.selectSetup)) {
                ForEach(preferences.setups) { Text($0.title).tag($0.id) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Divider()
            Button("edit setups…", action: actions.openSettings)
        } label: {
            Text("\(setup.title) ▾").lineLimit(1)
        }
        .cornerMenu()
        .accessibilityLabel("setup, \(setup.title)")
    }

    // MARK: - Buttons

    private var buttons: some View {
        HStack(spacing: 8) {
            switch engine.stage {
            case .ready:
                Button("start", action: actions.start).main()
            case .focusing:
                Button("pause", action: actions.pause)
                Button("end early", action: actions.endEarly)
            case .paused:
                Button("resume", action: actions.resume).main()
                Button("end early", action: actions.endEarly)
            case .resting:
                Button("skip break", action: actions.skipBreak)
                // Without this, a next round that starts by itself could only be ended once it had already
                // hidden everything.
                if preferences.startsNextRound {
                    Button("stop", action: actions.stopBreak)
                }
            }
        }
        .buttonStyle(PillButtonStyle())
        .padding(.horizontal, Metrics.margin)
    }
}

/// The chosen apps and what they mean right now. Pressing it opens the list to choose from.
private struct AppsRow: View {
    let words: String
    let setup: Setup
    let isOpenToAll: Bool
    /// The words ask to choose, so all of them look like what to press.
    let isInvitation: Bool
    let choose: () -> Void
    @State private var isHovered = false

    /// Three is what fits next to the words, which say how many there are.
    private var shown: [AppRef] {
        isOpenToAll ? [] : Array(setup.apps.prefix(3))
    }

    var body: some View {
        Button(action: choose) {
            HStack(spacing: 8) {
                ForEach(shown) { app in
                    Image(nsImage: AppIcons.image(for: app.bundleID))
                        .resizable()
                        .frame(width: 24, height: 24)
                }
                if isInvitation {
                    link(words)
                } else {
                    Text(words).lineLimit(1)
                    if setup.apps.isEmpty {
                        link("choose")
                    }
                }
            }
            .foregroundStyle(isHovered ? Palette.bigText : Palette.text)
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(isHovered ? Palette.button : .clear, in: .rect(cornerRadius: 10))
        }
        .buttonStyle(QuietButtonStyle())
        .onHover { isHovered = $0 }
        .font(Mono.regular(12))
        .frame(height: 28)
        .padding(.horizontal, Metrics.margin - 10)
        .help("choose apps")
        .accessibilityLabel(isInvitation ? words : "\(words), choose apps")
    }

    private func link(_ words: String) -> some View {
        Text(words).lineLimit(1).underline().foregroundStyle(Palette.main)
    }
}

private extension Button {
    /// The one Return presses.
    func main() -> some View {
        buttonStyle(PillButtonStyle(isMain: true)).keyboardShortcut(.defaultAction)
    }
}

private extension View {
    func cornerMenu() -> some View {
        menuStyle(.button).buttonStyle(QuietButtonStyle()).menuIndicator(.hidden).fixedSize()
    }
}
