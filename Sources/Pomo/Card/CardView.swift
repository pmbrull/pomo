import PomoKit
import SwiftUI

/// The small card: what happened on the left, how long it lasts on the clock.
struct CardView: View {
    let text: CardText
    /// The blocked app, in grey.
    let icon: NSImage?
    let clock: MiniClock
    let tone: DialFace.Tone

    var body: some View {
        HStack(spacing: 15) {
            if let icon {
                Image(nsImage: AppIcons.waiting(icon))
                    .resizable()
                    .frame(width: 36, height: 36)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(text.title).font(Mono.medium(16)).foregroundStyle(Palette.cardTitle)
                Text(text.body).font(Mono.regular(12.5)).foregroundStyle(Palette.cardText)
            }
            .lineLimit(1)
            .frame(
                minWidth: icon == nil ? Metrics.cardWordsAlone : Metrics.cardWords, alignment: .leading
            )
            MiniClockView(clock: clock, tone: tone, size: 50)
        }
        .padding(.leading, icon == nil ? 26 : 22)
        .padding(.trailing, 15)
        .padding(.vertical, 13)
        .background(
            LinearGradient(colors: Palette.card, startPoint: .top, endPoint: .bottom), in: shape
        )
        .overlay(shape.strokeBorder(Palette.cardEdge))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }

    private var shape: Capsule {
        Capsule(style: .circular)
    }
}
