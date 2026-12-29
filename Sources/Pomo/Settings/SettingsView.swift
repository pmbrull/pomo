import PomoKit
import SwiftUI

enum SettingsPage: Hashable {
    case setup(UUID)
    case general
}

/// The live window.
struct SettingsView: View {
    let coordinator: Coordinator
    @State private var page: SettingsPage
    @State private var installed: [AppRef] = []

    init(coordinator: Coordinator) {
        self.coordinator = coordinator
        _page = State(initialValue: .setup(coordinator.preferences.currentID))
    }

    var body: some View {
        SettingsContent(
            preferences: coordinator.preferences, isRunning: coordinator.engine.stage != .ready,
            installed: installed, page: $page, change: { coordinator.change($0) }
        )
        .task { installed = await AppCatalogue.all() }
    }
}

struct SettingsContent: View {
    let preferences: Preferences
    let isRunning: Bool
    let installed: [AppRef]
    @Binding var page: SettingsPage
    let change: (@escaping (inout Preferences) -> Void) -> Void

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Palette.line.frame(width: 1)
            Group {
                if case let .setup(id) = page,
                   let setup = preferences.setups.first(where: { $0.id == id })
                {
                    editor(setup)
                } else {
                    GeneralPage(preferences: preferences, change: change)
                }
            }
            .padding(.horizontal, 26)
            .padding(.top, 34)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: Metrics.settings.width, height: Metrics.settings.height)
        .background(LinearGradient(colors: Palette.panel, startPoint: .top, endPoint: .bottom))
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
    }

    private func editor(_ setup: Setup) -> some View {
        SetupEditor(
            setup: setup, installed: installed, keptBecause: reasonToKeep(setup),
            edit: { edit in
                change { preferences in
                    // What it is by now, and not what it was when this view was made.
                    guard var latest = preferences.setups.first(where: { $0.id == setup.id })
                    else { return }
                    edit(&latest)
                    preferences.update(latest)
                }
            },
            remove: { remove(setup) }
        )
        // Typed text and the order of the list belong to one setup only.
        .id(setup.id)
    }

    private func reasonToKeep(_ setup: Setup) -> String? {
        if isRunning, setup.id == preferences.currentID {
            return "in use right now"
        }
        return preferences.setups.count == 1 ? "the only setup" : nil
    }

    private func remove(_ setup: Setup) {
        let rest = preferences.setups.filter { $0.id != setup.id }
        change { $0.remove(setup.id) }
        page = rest.first.map { .setup($0.id) } ?? .general
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(preferences.setups) { setup in
                row(setup.title, page: .setup(setup.id), isInUse: setup.id == preferences.currentID)
            }
            Button(action: add) {
                Text("+ new setup")
                    .foregroundStyle(Palette.smallText)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            }
            .buttonStyle(QuietButtonStyle())
            Spacer()
            row("general", page: .general, isInUse: false)
        }
        .font(Mono.regular(12.5))
        .padding(.horizontal, 10)
        // Clear of the window's own buttons.
        .padding(.top, 44)
        .padding(.bottom, 14)
        .frame(width: Metrics.sidebar)
        .background(Palette.sidebar)
    }

    private func row(_ title: String, page target: SettingsPage, isInUse: Bool) -> some View {
        Button { page = target } label: {
            HStack {
                Text(title).lineLimit(1)
                Spacer(minLength: 4)
                if isInUse {
                    Circle().fill(Palette.main).frame(width: 6, height: 6)
                }
            }
            .foregroundStyle(page == target ? Palette.bigText : Palette.text)
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(page == target ? Palette.selected : .clear, in: .rect(cornerRadius: 8))
        }
        .buttonStyle(QuietButtonStyle())
        .accessibilityLabel(isInUse ? "\(title), in use" : title)
        .accessibilityAddTraits(page == target ? .isSelected : [])
    }

    private func add() {
        var fresh: UUID?
        change { preferences in
            fresh = preferences.add()
            // With nothing running, a setup somebody just made is the one they want to use.
            if !isRunning, let fresh {
                preferences.select(fresh)
            }
        }
        if let fresh {
            page = .setup(fresh)
        }
    }
}
