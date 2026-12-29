import AppKit
import PomoKit
import SwiftUI

/// What stands in front of a blocked app in full screen: the clock, and when it opens again.
struct CurtainView: View {
    let words: CardText
    /// Asked every second, because the hands move.
    let face: () -> DialFace

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            VStack(spacing: 4) {
                DialView(face: face(), dial: Dial(), clock: ClockText(), onDrag: { _ in })
                Text(words.title)
                    .font(Mono.extraLight(29)).tracking(-1.3)
                    .foregroundStyle(Palette.bigText)
                Text(words.body)
                    .font(Mono.regular(12))
                    .foregroundStyle(Palette.smallText)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: Palette.panel, startPoint: .top, endPoint: .bottom))
        .environment(\.colorScheme, .dark)
    }
}

/// Covers what cannot be hidden. macOS ignores hiding in full screen, and with two displays such an app
/// stays in plain sight while you work on the other one (ADR-0001).
@MainActor
final class CurtainController {
    private var curtains: [NSRunningApplication: [OverlayPanel]] = [:]

    func isCovering(_ app: NSRunningApplication) -> Bool {
        curtains[app] != nil
    }

    /// Called again and again for as long as the app is there.
    func cover(_ app: NSRunningApplication, at places: [NSRect], with view: CurtainView) {
        guard curtains[app]?.map(\.frame) != places else { return }
        uncover(app)
        curtains[app] = places.map { place in
            let curtain = OverlayPanel(view, level: .floating)
            curtain.setFrame(place, display: true)
            curtain.orderFrontRegardless()
            return curtain
        }
    }

    func uncover(_ app: NSRunningApplication) {
        curtains.removeValue(forKey: app)?.forEach { $0.orderOut(nil) }
    }
}
