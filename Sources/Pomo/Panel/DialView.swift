import PomoKit
import SwiftUI

/// The clock: real time on the hands, study time as a slice, its start and end written beside it.
struct DialView: View {
    let face: DialFace
    let dial: Dial
    let clock: ClockText
    /// The new round length, while the end marker is being dragged.
    let onDrag: (Int) -> Void

    private static let space = "dial"
    private static let grabSize: CGFloat = 40

    var body: some View {
        Canvas { context, _ in draw(in: context) }
            .frame(width: Dial.size.width, height: Dial.size.height)
            .accessibilityElement()
            .accessibilityLabel(spoken)
            .accessibilityAddTraits(.isImage)
            .overlay {
                if face.isDraggable {
                    handle
                }
            }
            .coordinateSpace(.named(Self.space))
    }

    private var minutes: Int {
        Int((face.span.seconds / 60).rounded())
    }

    private var spoken: String {
        let kind = face.tone == .focus ? "round" : "break"
        let times = "\(clock.string(face.span.start)) to \(clock.string(face.span.end))"
        return "clock, \(clock.string(face.now)), \(kind) from \(times)"
    }

    private var handle: some View {
        Circle()
            .fill(.clear)
            .contentShape(.circle)
            .frame(width: Self.grabSize, height: Self.grabSize)
            .pointerStyle(.grabIdle)
            .position(Dial.point(at: face.arcs(on: dial).end, radius: Dial.radius + 3))
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
                    .onChanged { drag in
                        // A press alone must not move the marker, only a pull.
                        guard hypot(drag.translation.width, drag.translation.height) > 2
                        else { return }
                        onDrag(dial.minutes(
                            draggedTo: drag.location, start: face.span.start, current: minutes
                        ))
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("round length")
            .accessibilityValue("\(minutes) minutes, until \(clock.string(face.span.end))")
            .accessibilityAdjustableAction { direction in
                onDrag(minutes + (direction == .increment ? 1 : -1) * Limits.focusStep)
            }
    }
}

// MARK: - Drawing

private extension DialView {
    var colours: SliceColours {
        face.tone == .focus ? .focus : .rest
    }

    func draw(in context: GraphicsContext) {
        let arcs = face.arcs(on: dial)
        drawFace(in: context)
        drawSlice(arcs, in: context)
        drawTicks(in: context)
        drawEnds(arcs, in: context)
        drawHands(in: context)
    }

    func drawFace(in context: GraphicsContext) {
        let radius = Dial.radius + 5
        let disc = circle(radius)
        let light = CGPoint(x: Dial.centre.x, y: Dial.centre.y - radius * 0.16)
        context.fill(disc, with: .radialGradient(
            Gradient(colors: Palette.face), center: light, startRadius: 0, endRadius: radius * 1.24
        ))
        context.stroke(disc, with: .color(Palette.faceEdge), lineWidth: 1)
    }

    func drawSlice(_ arcs: DialFace.Arcs, in context: GraphicsContext) {
        let shading = GraphicsContext.Shading.radialGradient(
            colours.slice, center: Dial.centre, startRadius: 0, endRadius: Dial.radius + 2
        )
        if face.isPlanned {
            var faint = context
            faint.opacity = 0.42
            faint.fill(sector(from: arcs.start, to: arcs.end), with: shading)
            let dashes = StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1.5, 5])
            context.stroke(
                rim(from: arcs.start, to: arcs.end),
                with: .color(colours.rim),
                style: dashes
            )
        } else {
            context.fill(sector(from: arcs.start, to: arcs.now), with: .color(colours.gone))
            context.fill(sector(from: arcs.now, to: arcs.end), with: shading)
            context.stroke(
                rim(from: arcs.now, to: arcs.end),
                with: .color(colours.rim),
                lineWidth: 2.6
            )
        }
        if face.breakAfter > 0 {
            let coming = SliceColours.rest.rim.opacity(0.55)
            context.stroke(
                rim(from: arcs.end + 3, to: arcs.breakEnd), with: .color(coming), lineWidth: 2.6
            )
        }
    }

    func drawTicks(in context: GraphicsContext) {
        for minute in 0 ..< 60 {
            let isFive = minute % 5 == 0
            context.stroke(
                line(
                    at: Double(minute) * 6,
                    from: Dial.radius - (isFive ? 7 : 3),
                    to: Dial.radius - 1
                ),
                with: .color(Palette.marks.opacity(isFive ? 0.85 : 0.34)),
                style: StrokeStyle(lineWidth: isFive ? 1.7 : 0.9, lineCap: .round)
            )
        }
        for hour in [12, 3, 6, 9] {
            let number = Text(verbatim: "\(hour)").font(Mono.light(13.5))
                .foregroundStyle(Palette.marks)
            context.draw(number, at: Dial.point(at: Double(hour) * 30, radius: Dial.radius - 19))
        }
    }

    func drawEnds(_ arcs: DialFace.Arcs, in context: GraphicsContext) {
        let labels = Dial.labelDegrees(start: arcs.start, end: arcs.end)
        let ends = [
            (arcs.start, labels.start, face.span.start),
            (arcs.end, labels.end, face.span.end),
        ]
        for (degrees, labelDegrees, time) in ends {
            context.stroke(
                line(at: degrees, from: 12, to: Dial.radius - 12),
                with: .color(Palette.ends.opacity(0.5)), lineWidth: 1
            )
            context.stroke(
                line(at: degrees, from: Dial.radius - 11, to: Dial.radius + 6),
                with: .color(Palette.ends), style: StrokeStyle(lineWidth: 3.6, lineCap: .round)
            )
            let label = Text(verbatim: clock.string(time))
                .font(Mono.medium(11.5)).foregroundStyle(Palette.ends)
            context.draw(label, at: Dial.labelPoint(at: labelDegrees))
        }
        if face.isDraggable {
            let knob = circle(7.5, around: Dial.point(at: arcs.end, radius: Dial.radius + 3))
            context.fill(knob, with: .color(Palette.ends))
            context.stroke(knob, with: .color(Palette.hole), lineWidth: 2.5)
        }
    }

    func drawHands(in context: GraphicsContext) {
        let hour = line(at: dial.hourDegrees(face.now), from: -9, to: Dial.radius * 0.5)
        let minute = line(at: dial.minuteDegrees(face.now), from: -12, to: Dial.radius * 0.81)
        for (hand, width) in [(hour, 5.6), (minute, 3.2)] {
            let style = StrokeStyle(lineWidth: width, lineCap: .round)
            context.stroke(hand, with: .color(Palette.hands), style: style)
        }
        context.fill(circle(5.4), with: .color(Palette.hands))
        context.fill(circle(1.9), with: .color(Palette.hole))
    }

    // MARK: Shapes

    func circle(_ radius: CGFloat, around centre: CGPoint = Dial.centre) -> Path {
        Path(ellipseIn: CGRect(
            x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2
        ))
    }

    func line(at degrees: Double, from inner: CGFloat, to outer: CGFloat) -> Path {
        Path { path in
            path.move(to: Dial.point(at: degrees, radius: inner))
            path.addLine(to: Dial.point(at: degrees, radius: outer))
        }
    }

    func rim(from start: Double, to end: Double) -> Path {
        arc(from: start, to: end, radius: Dial.radius + 1.5, fromCentre: false)
    }

    func sector(from start: Double, to end: Double) -> Path {
        arc(from: start, to: end, radius: Dial.radius, fromCentre: true)
    }

    private func arc(
        from start: Double, to end: Double, radius: CGFloat, fromCentre: Bool
    ) -> Path {
        guard end - start > 0.01 else { return Path() }
        // A whole turn has no start and end to join, so a wedge would draw a line to the middle.
        guard end - start < 359.9 else { return circle(radius) }
        return Path { path in
            if fromCentre {
                path.move(to: Dial.centre)
            }
            path.addArc(
                center: Dial.centre, radius: radius,
                startAngle: .degrees(start - 90), endAngle: .degrees(end - 90), clockwise: false
            )
            if fromCentre {
                path.closeSubpath()
            }
        }
    }
}
