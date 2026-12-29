import PomoKit
import SwiftUI

/// Every app on this Mac, to tick.
struct AppPicker: View {
    let setup: Setup
    let installed: [AppRef]
    let toggle: (AppRef) -> Void
    @State private var query = ""
    /// The apps that were ticked when the list opened. They stay on top even when unticked, because a row
    /// that jumps away under the mouse is worse than one that is out of order.
    @State private var first: [AppRef]

    init(setup: Setup, installed: [AppRef], toggle: @escaping (AppRef) -> Void) {
        self.setup = setup
        self.installed = installed
        self.toggle = toggle
        _first = State(initialValue: setup.apps)
    }

    var body: some View {
        let rows = AppShelf.rows(installed: installed, first: first, matching: query)
        VStack(spacing: 0) {
            SearchField(prompt: "search apps", text: $query, note: "\(setup.apps.count) ticked")
            Palette.line.frame(height: 1)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { app in
                        Toggle(isOn: Binding(get: { setup.has(app) }, set: { _ in toggle(app) })) {
                            AppLabel(app: app)
                        }
                        .toggleStyle(TickStyle())
                    }
                    if rows.isEmpty, !query.isEmpty {
                        nothingFound
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .background(Palette.hovered, in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Palette.line))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var nothingFound: some View {
        VStack(spacing: 6) {
            Text("no app called “\(query)” here")
            Button("choose it yourself…") {
                guard let app = AppCatalogue.pick() else { return }
                if !first.contains(app) {
                    first.append(app)
                }
                if !setup.has(app) {
                    toggle(app)
                }
                query = ""
            }
            .buttonStyle(QuietButtonStyle())
            .foregroundStyle(Palette.main)
        }
        .font(Mono.regular(12))
        .foregroundStyle(Palette.smallText)
        .padding(.vertical, 28)
    }
}

private struct AppLabel: View {
    let app: AppRef

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: AppIcons.image(for: app.bundleID))
                .resizable()
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)
            Text(app.name)
                .font(Mono.regular(12.5)).foregroundStyle(Palette.text)
                .lineLimit(1)
        }
    }
}
