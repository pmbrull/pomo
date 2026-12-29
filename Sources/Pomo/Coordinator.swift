import Foundation
import Observation
import PomoKit

/// Holds the state and passes the time to the rules. It decides nothing: what happens when is in
/// `FocusEngine`, and what it looks like is in the views.
@MainActor
@Observable
final class Coordinator {
    private(set) var engine = FocusEngine()
    private(set) var preferences: Preferences

    @ObservationIgnored let wallClock: WallClock
    /// Called after anything changed, and when the clock hands should move.
    @ObservationIgnored var onChange: () -> Void = {}
    @ObservationIgnored var onHappening: (Happening) -> Void = { _ in }

    @ObservationIgnored private let store: PreferencesStore
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var activity: NSObjectProtocol?

    init(store: PreferencesStore, wallClock: WallClock) {
        self.store = store
        self.wallClock = wallClock
        preferences = store.load()
        if store.isFirstLaunch {
            store.save(preferences)
        }
    }

    var setup: Setup {
        preferences.current
    }

    /// The clock face as it is this moment.
    var face: DialFace {
        engine.face(setup, now: wallClock.now())
    }

    // MARK: - Buttons

    func start() {
        act { $0.start(setup, now: $1) }
    }

    func pause() {
        act { $0.pause(now: $1) }
    }

    func resume() {
        act { $0.resume(now: $1) }
    }

    func endEarly() {
        act { $0.endEarly(now: $1) }
    }

    func skipBreak() {
        act { $0.skipBreak(setup, now: $1) }
    }

    func stopBreak() {
        act { $0.stopBreak(now: $1) }
    }

    func change(_ edit: (inout Preferences) -> Void) {
        var next = preferences
        edit(&next)
        guard next != preferences else { return }
        preferences = next
        store.save(next)
        tick()
    }

    // MARK: - Time

    /// Catches up with the clock. Safe to call at any moment, as often as anybody likes.
    func tick() {
        var happening: Happening?
        act { engine, now in
            happening = engine.advance(
                setup,
                startsNextRound: preferences.startsNextRound,
                now: now
            )
        }
        if let happening {
            onHappening(happening)
        }
    }

    private func act(_ step: (inout FocusEngine, Date) -> Void) {
        let now = wallClock.now()
        var next = engine
        step(&next, now)
        if next != engine {
            engine = next
        }
        scheduleNextLook(after: now)
        stayAwakeWhileRunning()
        onChange()
    }

    private func scheduleNextLook(after now: Date) {
        timer?.invalidate()
        let wait = wallClock.wait(until: engine.nextLook(after: now, setup: setup))
        let next = Timer(timeInterval: wait, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        next.tolerance = min(wait * 0.1, 0.2)
        // Common modes, or the clock would stop while a menu is open.
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    /// macOS slows down apps with no window, and a round that ends half a minute late is wrong. The Mac
    /// itself may still go to sleep.
    private func stayAwakeWhileRunning() {
        let isRunning = switch engine.stage {
        case .focusing, .resting: true
        case .ready, .paused: false
        }
        if isRunning, activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(
                options: .userInitiatedAllowingIdleSystemSleep, reason: "a round is running"
            )
        } else if !isRunning, let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
    }
}
