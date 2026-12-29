import SwiftUI

/// A number with a button on each side.
struct NumberBox: View {
    let label: String
    let value: Int
    let unit: String
    let range: ClosedRange<Int>
    var step = 1
    let set: (Int) -> Void

    var body: some View {
        VStack(spacing: 3) {
            Text(label).font(Mono.regular(11)).foregroundStyle(Palette.smallText)
            HStack(spacing: 0) {
                button("−", by: -step)
                Text("\(value)")
                    .font(Mono.light(21)).foregroundStyle(Palette.bigText)
                    .frame(maxWidth: .infinity)
                button("+", by: step)
            }
            Text(unit).font(Mono.regular(10)).foregroundStyle(Palette.smallText.opacity(0.8))
        }
        .lineLimit(1)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background(Palette.hovered, in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Palette.line))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value) \(unit)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(by: step)
            case .decrement: change(by: -step)
            @unknown default: break
            }
        }
    }

    private func button(_ sign: String, by amount: Int) -> some View {
        Button { change(by: amount) } label: {
            Text(sign).font(Mono.light(17)).frame(width: 34, height: 26)
        }
        .buttonStyle(QuietButtonStyle())
        .foregroundStyle(Palette.text)
        .opacity(range.contains(value + amount) ? 1 : 0.25)
        .buttonRepeatBehavior(.enabled)
    }

    private func change(by amount: Int) {
        guard range.contains(value + amount) else { return }
        set(value + amount)
    }
}

/// A choice between a few words, side by side.
struct ChoiceBar<Value: Hashable>: View {
    let label: String
    let options: [(value: Value, name: String)]
    let selection: Value
    let choose: (Value) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let isChosen = option.value == selection
                Button { choose(option.value) } label: {
                    Text(option.name)
                        .font(isChosen ? Mono.medium(12) : Mono.regular(12))
                        .foregroundStyle(isChosen ? Palette.mainText : Palette.text)
                        .padding(.horizontal, 14)
                        .frame(height: 26)
                        .background(isChosen ? Palette.main : .clear, in: Capsule(style: .circular))
                }
                .buttonStyle(QuietButtonStyle())
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Palette.button, in: Capsule(style: .circular))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

struct SearchField: View {
    let prompt: String
    @Binding var text: String
    /// Shown at the other end.
    let note: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11)).foregroundStyle(Palette.smallText)
                .accessibilityHidden(true)
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(Palette.smallText))
                .textFieldStyle(.plain)
            Text(note).foregroundStyle(Palette.smallText)
        }
        .font(Mono.regular(12))
        .foregroundStyle(Palette.text)
        .padding(.horizontal, 12)
        .frame(height: 36)
    }
}

/// A switch in the panel's colours.
struct SwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 16) {
                configuration.label.frame(maxWidth: .infinity, alignment: .leading)
                Capsule(style: .circular)
                    .fill(configuration.isOn ? Palette.main : Palette.selected)
                    .frame(width: 36, height: 21)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(Palette.hands).padding(2.5)
                    }
            }
        }
        .buttonStyle(QuietButtonStyle())
    }
}

/// A row to tick.
struct TickStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Row(configuration: configuration)
    }

    private struct Row: View {
        let configuration: Configuration
        @State private var isHovered = false

        var body: some View {
            Button { configuration.isOn.toggle() } label: {
                HStack(spacing: 10) {
                    configuration.label.frame(maxWidth: .infinity, alignment: .leading)
                    RoundedRectangle(cornerRadius: 5)
                        .fill(configuration.isOn ? Palette.main : .clear)
                        .strokeBorder(configuration.isOn ? .clear : Palette.buttonEdge)
                        .frame(width: 17, height: 17)
                        .overlay {
                            if configuration.isOn {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(Palette.mainText)
                            }
                        }
                }
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(isHovered ? Palette.hovered : .clear)
            }
            .buttonStyle(QuietButtonStyle())
            .onHover { isHovered = $0 }
        }
    }
}
