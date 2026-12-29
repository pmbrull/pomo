import AppKit
import PomoKit
import SwiftUI

/// The small clock, in the menu bar and on the card: two hands and the time that is left.
struct MiniClock {
    struct Ink {
        let ring: CGColor
        let hands: CGColor
        let slice: CGColor
        /// Small sizes need heavier lines to survive.
        let isSmall: Bool
    }

    let hour: Double
    let minute: Double
    /// Degrees still to go, `nil` when nothing is running.
    let left: ClosedRange<Double>?

    init(face: DialFace, dial: Dial, isRunning: Bool) {
        let arcs = face.arcs(on: dial)
        hour = dial.hourDegrees(face.now)
        minute = dial.minuteDegrees(face.now)
        left = isRunning && arcs.end > arcs.now ? arcs.now ... arcs.end : nil
    }

    /// Draws with the y axis pointing down, in a square of `size`.
    func draw(in context: CGContext, size: CGFloat, ink: Ink) {
        context.saveGState()
        defer { context.restoreGState() }
        context.scaleBy(x: size / 20, y: size / 20)
        let centre = CGPoint(x: 10, y: 10)

        if let left {
            context.setFillColor(ink.slice)
            if left.upperBound - left.lowerBound < 359.9 {
                context.move(to: centre)
            }
            context.addArc(
                center: centre, radius: 8.6,
                startAngle: (left.lowerBound - 90) * .pi / 180,
                endAngle: (left.upperBound - 90) * .pi / 180, clockwise: false
            )
            context.fillPath()
        }

        context.setLineWidth(ink.isSmall ? 1.5 : 0.8)
        context.setStrokeColor(ink.ring)
        context.strokeEllipse(in: CGRect(x: 1.3, y: 1.3, width: 17.4, height: 17.4))

        context.setLineCap(.round)
        context.setStrokeColor(ink.hands)
        let hands = [(hour, 4.3, ink.isSmall ? 1.7 : 1.2), (minute, 6.6, ink.isSmall ? 1.5 : 0.9)]
        for (degrees, length, width) in hands {
            let radians = degrees * .pi / 180
            context.setLineWidth(width)
            context.move(to: centre)
            context.addLine(to: CGPoint(
                x: centre.x + length * sin(radians), y: centre.y - length * cos(radians)
            ))
            context.strokePath()
        }
    }
}

struct MiniClockView: View {
    let clock: MiniClock
    let tone: DialFace.Tone
    let size: CGFloat

    var body: some View {
        Canvas { context, _ in
            context.withCGContext { cgContext in
                clock.draw(in: cgContext, size: size, ink: ink)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var ink: MiniClock.Ink {
        let colours: SliceColours = tone == .focus ? .focus : .rest
        return MiniClock.Ink(
            ring: NSColor(tone == .focus ? Palette.hands : colours.rim).cgColor,
            hands: NSColor(Palette.hands).cgColor,
            slice: NSColor(colours.mini).cgColor,
            isSmall: false
        )
    }
}
