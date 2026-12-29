import SwiftUI

/// The rounded buttons at the bottom of the panel. The main one is filled.
struct PillButtonStyle: ButtonStyle {
    var isMain = false

    func makeBody(configuration: Configuration) -> some View {
        Pill(configuration: configuration, isMain: isMain)
    }

    /// A view of its own, because `@State` declared on a button style is never updated.
    private struct Pill: View {
        let configuration: Configuration
        let isMain: Bool
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(isMain ? Mono.medium(12.5) : Mono.regular(12.5))
                .foregroundStyle(isMain ? Palette.mainText : Palette.text)
                .frame(maxWidth: .infinity, minHeight: Metrics.buttonHeight)
                .background(fill, in: shape)
                .overlay(shape.strokeBorder(isMain ? .clear : Palette.buttonEdge))
                .opacity(configuration.isPressed ? 0.75 : 1)
                .contentShape(shape)
                .onHover { isHovered = $0 }
        }

        /// The default, continuous, leaves stray ticks where the border turns.
        private var shape: Capsule {
            Capsule(style: .circular)
        }

        private var fill: Color {
            if isMain {
                return isHovered ? Palette.mainHover : Palette.main
            }
            return isHovered ? Palette.buttonHover : Palette.button
        }
    }
}

/// Text that can be pressed, for the small choices in the panel's corners.
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect)
    }
}
