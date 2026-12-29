import Foundation

/// How a blocked app looks at one moment.
public struct Sighting: Equatable, Sendable {
    public enum Showing: Sendable {
        case nothing
        case window
        case fullScreen
    }

    /// What is on screen.
    public let showing: Showing
    /// What macOS says about the app, which is not always the same thing.
    public let isHidden: Bool
    public let isInFront: Bool
    public let isLaunching: Bool

    public init(
        showing: Showing,
        isHidden: Bool,
        isInFront: Bool = false,
        isLaunching: Bool = false
    ) {
        self.showing = showing
        self.isHidden = isHidden
        self.isInFront = isInFront
        self.isLaunching = isLaunching
    }
}

public enum BounceStep: Equatable, Sendable {
    /// Hide it, after bringing an allowed app forward if this one is in front.
    case push(lookAgainIn: TimeInterval)
    case unhide(lookAgainIn: TimeInterval)
    /// Put something in front of it.
    case cover(lookAgainIn: TimeInterval)
    case watch(lookAgainIn: TimeInterval)
    case done
    case gaveUp
}

/// Getting one blocked app out of sight.
///
/// Asking it to hide once is not enough (ADR-0001). macOS says that failed when it worked, an app that is
/// still launching comes back by itself, a window that opens while its app is being hidden stays, and full
/// screen ignores hiding altogether. All of it was measured, so pomo looks, acts, and looks again.
public struct Chase: Sendable {
    private static let patience: TimeInterval = 10
    private static let calm: TimeInterval = 3
    private static let longestLaunch: TimeInterval = 60
    private static let mostUnhides = 6

    private var calmSince: Date?
    private var pushingSince: Date?
    private var stuckSince: Date?
    private var unhides = 0

    public init() {}

    public mutating func next(_ seen: Sighting, now: Date) -> BounceStep {
        let isCalledGone = seen.isHidden && !seen.isInFront
        let isGone = isCalledGone && seen.showing == .nothing
        calmSince = isGone ? calmSince ?? now : nil
        stuckSince = isCalledGone && !isGone ? stuckSince ?? now : nil
        pushingSince = isCalledGone ? nil : pushingSince ?? now

        if let calmSince {
            let enough = seen.isLaunching ? Self.longestLaunch : Self.calm
            return now.timeIntervalSince(calmSince) >= enough ? .done : .watch(lookAgainIn: 0.2)
        }
        if let stuckSince {
            return cure(seen, stuckFor: now.timeIntervalSince(stuckSince))
        }
        let pushed = now.timeIntervalSince(pushingSince ?? now)
        guard pushed < (seen.isLaunching ? Self.longestLaunch : Self.patience) else {
            return seen.showing == .nothing && !seen.isInFront ? .done : .gaveUp
        }
        return .push(lookAgainIn: pushed < 1 ? 0.05 : 0.25)
    }

    /// Called hidden and still on screen. Hiding it again does nothing to such a window.
    private mutating func cure(_ seen: Sighting, stuckFor: TimeInterval) -> BounceStep {
        if seen.showing == .fullScreen {
            // macOS may be on its way out of that space already.
            return stuckFor >= 0.3 ? .cover(lookAgainIn: 0.25) : .watch(lookAgainIn: 0.05)
        }
        // A window takes a moment to go.
        guard stuckFor >= 0.15 else { return .watch(lookAgainIn: 0.05) }
        guard unhides < Self.mostUnhides else { return .gaveUp }
        unhides += 1
        stuckSince = nil
        return .unhide(lookAgainIn: 0.05)
    }
}
