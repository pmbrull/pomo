import Foundation

/// What the clock has to show at one moment.
public struct DialFace: Equatable, Sendable {
    public enum Tone: Sendable { case focus, rest }

    public let now: Date
    public let span: Span
    public let tone: Tone
    /// Not fixed yet: the slice slides along with the time.
    public let isPlanned: Bool
    public let isDraggable: Bool
    /// Minutes of break after the slice, 0 for none.
    public let breakAfter: Int

    public struct Arcs: Equatable, Sendable {
        public let start: Double
        public let now: Double
        public let end: Double
        public let breakEnd: Double
    }

    public func arcs(on dial: Dial) -> Arcs {
        let start = dial.minuteDegrees(span.start)
        let gone = min(max(now.timeIntervalSince(span.start), 0), span.seconds)
        let end = start + span.seconds / 10
        return Arcs(
            start: start, now: start + gone / 10, end: end, breakEnd: end + Double(breakAfter) * 6
        )
    }
}

public extension FocusEngine {
    func face(_ setup: Setup, now: Date) -> DialFace {
        let breakAfter = isLastRound(of: setup) ? setup.longBreakMinutes : setup.breakMinutes
        switch stage {
        case .ready:
            return DialFace(
                now: now, span: Span(start: now, minutes: setup.focusMinutes), tone: .focus,
                isPlanned: true, isDraggable: true, breakAfter: breakAfter
            )
        case let .focusing(span):
            return DialFace(
                now: now, span: span, tone: .focus,
                isPlanned: false, isDraggable: false, breakAfter: breakAfter
            )
        case let .paused(remaining):
            return DialFace(
                now: now, span: Span(start: now, seconds: remaining), tone: .focus,
                isPlanned: true, isDraggable: false, breakAfter: breakAfter
            )
        case let .resting(span, _):
            return DialFace(
                now: now, span: span, tone: .rest,
                isPlanned: false, isDraggable: false, breakAfter: 0
            )
        }
    }
}
