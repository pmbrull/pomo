import PomoKit
import SwiftUI

/// One setup: its name, its lengths and its apps.
struct SetupEditor: View {
    let setup: Setup
    let installed: [AppRef]
    /// Why it cannot be removed right now, if it cannot.
    let keptBecause: String?
    let edit: (@escaping (inout Setup) -> Void) -> Void
    let remove: () -> Void
    @State private var name: String

    init(
        setup: Setup, installed: [AppRef], keptBecause: String?,
        edit: @escaping (@escaping (inout Setup) -> Void) -> Void, remove: @escaping () -> Void
    ) {
        self.setup = setup
        self.installed = installed
        self.keptBecause = keptBecause
        self.edit = edit
        self.remove = remove
        _name = State(initialValue: setup.name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            TextField("name", text: $name, prompt: Text("name").foregroundStyle(Palette.smallText))
                .textFieldStyle(.plain)
                .font(Mono.extraLight(27)).foregroundStyle(Palette.bigText)
                .onChange(of: name) {
                    if name.count > Limits
                        .nameLength
                    {
                        name = String(name.prefix(Limits.nameLength))
                    }
                    edit { $0.name = name }
                }
            lengths
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ChoiceBar(
                        label: "what the ticks mean",
                        options: [(BlockMode.only, "only these"), (.except, "all but these")],
                        selection: setup.mode
                    ) { mode in edit { $0.mode = mode } }
                    Spacer()
                }
                Text(setup.ruleText).font(Mono.regular(11.5)).foregroundStyle(Palette.smallText)
            }
            AppPicker(setup: setup, installed: installed) { app in edit { $0.toggle(app) } }
            HStack {
                Spacer()
                if let keptBecause {
                    Text(keptBecause).foregroundStyle(Palette.smallText)
                } else {
                    Button("remove \(setup.title)", action: remove)
                        .buttonStyle(QuietButtonStyle())
                        .foregroundStyle(Palette.smallText)
                }
            }
            .font(Mono.regular(11.5))
        }
    }

    private var lengths: some View {
        HStack(spacing: 10) {
            NumberBox(
                label: "focus", value: setup.focusMinutes, unit: "min",
                range: Limits.focus, step: Limits.focusStep
            ) { minutes in edit { $0.focusMinutes = minutes } }
            NumberBox(
                label: "break",
                value: setup.breakMinutes,
                unit: "min",
                range: Limits.rest
            ) { minutes in
                edit { $0.breakMinutes = minutes }
            }
            NumberBox(
                label: "long break", value: setup.longBreakMinutes, unit: "min",
                range: Limits.longRest, step: 5
            ) { minutes in edit { $0.longBreakMinutes = minutes } }
            NumberBox(
                label: "rounds",
                value: setup.rounds,
                unit: "per long break",
                range: Limits.rounds
            ) { rounds in
                edit { $0.rounds = rounds }
            }
        }
    }
}
