import PomoKit
import SwiftUI

struct GeneralPage: View {
    let preferences: Preferences
    let change: (@escaping (inout Preferences) -> Void) -> Void
    @State private var opensAtLogin = LaunchAtLogin.isOn
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("general")
                .font(Mono.extraLight(27)).foregroundStyle(Palette.bigText)
                .padding(.bottom, 14)
            row("chime", "when a round or a break ends", isOn: Binding(
                get: { preferences.chimes }, set: { isOn in change { $0.chimes = isOn } }
            ))
            row("next round by itself", "after a break, without pressing start", isOn: Binding(
                get: { preferences.startsNextRound },
                set: { isOn in change { $0.startsNextRound = isOn } }
            ))
            row("open at login", "so the clock is always there", isOn: Binding(
                get: { opensAtLogin },
                set: { wanted in
                    problem = LaunchAtLogin.set(wanted)
                    opensAtLogin = LaunchAtLogin.isOn
                }
            ))
            if let problem {
                Text(problem)
                    .font(Mono.regular(11.5)).foregroundStyle(Palette.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
            }
            Spacer()
            Text("pomo \(Self.version)").font(Mono.regular(11.5)).foregroundStyle(Palette.smallText)
        }
    }

    private static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "from source"
    }

    private func row(_ title: String, _ detail: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(Mono.medium(13)).foregroundStyle(Palette.text)
                Text(detail).font(Mono.regular(11.5)).foregroundStyle(Palette.smallText)
            }
        }
        .toggleStyle(SwitchStyle())
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) { Palette.line.frame(height: 1) }
    }
}
