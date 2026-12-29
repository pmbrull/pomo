import Foundation

public struct Span: Sendable, Equatable {
    public let start: Date
    public let end: Date

    public init(start: Date, seconds: TimeInterval) {
        self.start = start
        end = start.addingTimeInterval(seconds)
    }

    public init(start: Date, minutes: Int) {
        self.init(start: start, seconds: TimeInterval(minutes * 60))
    }

    public var seconds: TimeInterval {
        end.timeIntervalSince(start)
    }
}

public enum Stage: Sendable, Equatable {
    case ready
    case focusing(Span)
    case paused(remaining: TimeInterval)
    case resting(Span, isLong: Bool)
}

/// Something worth a card and a chime.
public enum Happening: Sendable, Equatable {
    case focusStarted(Span)
    case breakStarted(Span, isLong: Bool)
    case breakEnded(Date)

    var date: Date {
        switch self {
        case let .focusStarted(span), let .breakStarted(span, _): span.start
        case let .breakEnded(date): date
        }
    }
}

/// Rounds, breaks and pauses. It is told the time and never reads a clock, so a whole afternoon can be
/// tested in a millisecond.
public struct FocusEngine: Sendable, Equatable {
    /// How late an ending may be noticed and still be news. Later than this the Mac was asleep.
    static let newsworthy: TimeInterval = 60

    public private(set) var stage: Stage = .ready
    /// Rounds finished since the last long break.
    public private(set) var roundsDone = 0
    private var readySince: Date?

    public init() {}

    public var isBlocking: Bool {
        if case .focusing = stage {
            return true
        }
        return false
    }

    /// Which round of the set this is, counting the one being played.
    public func roundShown(of setup: Setup) -> Int {
        switch stage {
        case .focusing, .paused: min(roundsDone + 1, setup.rounds)
        case .ready, .resting: min(roundsDone, setup.rounds)
        }
    }

    public func isLastRound(of setup: Setup) -> Bool {
        roundsDone + 1 >= setup.rounds
    }

    public func minutesLeft(at now: Date) -> Int? {
        let seconds: TimeInterval
        switch stage {
        case .ready: return nil
        case let .paused(remaining): seconds = remaining
        case let .focusing(span), let .resting(span, _):
            seconds = min(span.end.timeIntervalSince(now), span.seconds)
        }
        return max(1, Int((seconds / 60).rounded(.up)))
    }

    // MARK: - Buttons

    public mutating func start(_ setup: Setup, now: Date) {
        guard stage == .ready else { return }
        forgetStaleRounds(setup, now: now)
        stage = .focusing(Span(start: now, minutes: setup.focusMinutes))
        readySince = nil
    }

    public mutating func pause(now: Date) {
        guard case let .focusing(span) = stage else { return }
        stage = .paused(remaining: min(max(span.end.timeIntervalSince(now), 1), span.seconds))
    }

    public mutating func resume(now: Date) {
        guard case let .paused(remaining) = stage else { return }
        stage = .focusing(Span(start: now, seconds: remaining))
    }

    public mutating func endEarly(now: Date) {
        switch stage {
        case .focusing, .paused: becomeReady(since: now)
        case .ready, .resting: return
        }
    }

    public mutating func skipBreak(_ setup: Setup, now: Date) {
        guard case .resting = stage else { return }
        stopBreak(now: now)
        start(setup, now: now)
    }

    public mutating func stopBreak(now: Date) {
        guard case let .resting(_, isLong) = stage else { return }
        if isLong {
            roundsDone = 0
        }
        becomeReady(since: now)
    }

    // MARK: - Time passing

    /// Catches up with the clock, however long ago it was last called. Each stage begins where the one
    /// before it ended, because the times are real times even if the Mac slept through them.
    public mutating func advance(
        _ setup: Setup, startsNextRound: Bool, now: Date
    ) -> Happening? {
        var latest: Happening?
        while let happening = step(setup, startsNextRound: startsNextRound, now: now) {
            latest = happening
        }
        forgetStaleRounds(setup, now: now)
        guard let latest, isNews(latest.date, now: now) else { return nil }
        return latest
    }

    private mutating func step(
        _ setup: Setup, startsNextRound: Bool, now: Date
    ) -> Happening? {
        switch stage {
        case let .focusing(span) where now >= span.end:
            let isLong = isLastRound(of: setup)
            let rest = Span(
                start: span.end, minutes: isLong ? setup.longBreakMinutes : setup.breakMinutes
            )
            roundsDone += 1
            stage = .resting(rest, isLong: isLong)
            return .breakStarted(rest, isLong: isLong)

        case let .resting(span, _) where now >= span.end:
            stopBreak(now: span.end)
            guard startsNextRound, isNews(span.end, now: now) else { return .breakEnded(span.end) }
            start(setup, now: now)
            return .focusStarted(Span(start: now, minutes: setup.focusMinutes))

        default:
            return nil
        }
    }

    /// When the screen or the stage next changes.
    public func nextLook(after now: Date, setup: Setup) -> Date {
        let minute = now.timeIntervalSinceReferenceDate / 60
        var moments = [Date(timeIntervalSinceReferenceDate: (minute.rounded(.down) + 1) * 60)]
        switch stage {
        case let .focusing(span), let .resting(span, _):
            let minutes = (span.end.timeIntervalSince(now) / 60).rounded(.up) - 1
            moments.append(span.end.addingTimeInterval(-minutes * 60))
            moments.append(span.end)
        case .ready where roundsDone > 0:
            if let readySince {
                moments.append(readySince + longBreak(setup))
            }
        case .ready, .paused:
            break
        }
        return moments.filter { $0 > now }.min() ?? now.addingTimeInterval(1)
    }

    // MARK: - Small print

    private func isNews(_ date: Date, now: Date) -> Bool {
        now.timeIntervalSince(date) < Self.newsworthy
    }

    private func longBreak(_ setup: Setup) -> TimeInterval {
        TimeInterval(setup.longBreakMinutes * 60)
    }

    private mutating func becomeReady(since date: Date) {
        stage = .ready
        readySince = date
    }

    /// Being away for as long as a long break is a long break.
    private mutating func forgetStaleRounds(_ setup: Setup, now: Date) {
        guard stage == .ready, let readySince,
              now.timeIntervalSince(readySince) >= longBreak(setup) else { return }
        roundsDone = 0
    }
}
