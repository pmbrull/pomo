import Foundation
@testable import PomoKit
import Testing

/// A clock for tests: minutes and seconds after a fixed moment that falls on a whole minute.
func at(_ minutes: Double, _ seconds: Double = 0) -> Date {
    Date(timeIntervalSince1970: 1_699_999_980 + minutes * 60 + seconds)
}

@Suite("Rounds")
struct FocusEngineTests {
    let study = Setup(name: "study")

    /// Plays whole rounds from the given minute, start pressed as soon as each break is over.
    func engine(after rounds: Int, from minute: Double = 0) -> (engine: FocusEngine, now: Double) {
        var engine = FocusEngine()
        var now = minute
        for _ in 0 ..< rounds {
            engine.start(study, now: at(now))
            now += 25
            _ = engine.advance(study, startsNextRound: false, now: at(now))
            guard case let .resting(span, _) = engine.stage else { return (engine, now) }
            now += span.end.timeIntervalSince(span.start) / 60
            _ = engine.advance(study, startsNextRound: false, now: at(now))
        }
        return (engine, now)
    }

    @Test("start marks 25 minutes from now and blocks")
    func start() {
        var engine = FocusEngine()
        #expect(engine.stage == .ready)
        #expect(!engine.isBlocking)
        #expect(engine.roundShown(of: study) == 0)
        engine.start(study, now: at(0))
        #expect(engine.stage == .focusing(Span(start: at(0), minutes: 25)))
        #expect(engine.isBlocking)
        #expect(engine.roundShown(of: study) == 1)
    }

    @Test("start does nothing while something is already running")
    func startTwice() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        engine.start(study, now: at(10))
        #expect(engine.stage == .focusing(Span(start: at(0), minutes: 25)))
    }

    @Test("nothing happens before the end")
    func beforeTheEnd() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        #expect(engine.advance(study, startsNextRound: false, now: at(24, 59)) == nil)
        #expect(engine.isBlocking)
    }

    @Test("the break starts where the round ended, not where the timer woke up")
    func breakStarts() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        let rest = Span(start: at(25), minutes: 5)
        let happening = engine.advance(study, startsNextRound: false, now: at(25, 2))
        #expect(happening == .breakStarted(rest, isLong: false))
        #expect(engine.stage == .resting(rest, isLong: false))
        #expect(engine.roundsDone == 1)
        #expect(!engine.isBlocking)
        #expect(engine.roundShown(of: study) == 1)
    }

    @Test("after the break it waits for start")
    func breakEnds() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        _ = engine.advance(study, startsNextRound: false, now: at(25))
        let happening = engine.advance(study, startsNextRound: false, now: at(30))
        #expect(happening == .breakEnded(at(30)))
        #expect(engine.stage == .ready)
        #expect(engine.roundShown(of: study) == 1)
    }

    @Test("the next round starts by itself when asked to")
    func startsNextRound() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        _ = engine.advance(study, startsNextRound: true, now: at(25))
        let next = Span(start: at(30, 1), minutes: 25)
        #expect(engine.advance(study, startsNextRound: true, now: at(30, 1)) == .focusStarted(next))
        #expect(engine.stage == .focusing(next))
        #expect(engine.roundShown(of: study) == 2)
    }

    @Test("the fourth break is the long one, and the count starts over after it")
    func longBreak() {
        var (engine, now) = engine(after: 3)
        #expect(engine.roundsDone == 3)
        engine.start(study, now: at(now))
        #expect(engine.roundShown(of: study) == 4)
        let rest = Span(start: at(now + 25), minutes: 15)
        let happening = engine.advance(study, startsNextRound: false, now: at(now + 25))
        #expect(happening == .breakStarted(rest, isLong: true))
        #expect(engine.roundShown(of: study) == 4)
        _ = engine.advance(study, startsNextRound: false, now: at(now + 40))
        #expect(engine.stage == .ready)
        #expect(engine.roundsDone == 0)
    }

    @Test("a pause keeps what is left and lets go of the apps")
    func pause() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        engine.pause(now: at(7))
        #expect(engine.stage == .paused(remaining: 18 * 60))
        #expect(!engine.isBlocking)
        #expect(engine.roundShown(of: study) == 1)
        #expect(engine.advance(study, startsNextRound: false, now: at(90)) == nil)
        engine.resume(now: at(100))
        #expect(engine.stage == .focusing(Span(start: at(100), seconds: 18 * 60)))
        #expect(engine.isBlocking)
    }

    @Test("ending early goes back to ready without counting the round")
    func endEarly() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        engine.endEarly(now: at(7))
        #expect(engine.stage == .ready)
        #expect(engine.roundsDone == 0)
        engine.start(study, now: at(8))
        engine.pause(now: at(9))
        engine.endEarly(now: at(10))
        #expect(engine.stage == .ready)
    }

    @Test("skipping a break starts the next round at once")
    func skipBreak() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        _ = engine.advance(study, startsNextRound: false, now: at(25))
        engine.skipBreak(study, now: at(26))
        #expect(engine.stage == .focusing(Span(start: at(26), minutes: 25)))
        #expect(engine.roundShown(of: study) == 2)
    }

    @Test("skipping the long break starts a new set")
    func skipLongBreak() {
        var (engine, now) = engine(after: 3)
        engine.start(study, now: at(now))
        _ = engine.advance(study, startsNextRound: false, now: at(now + 25))
        engine.skipBreak(study, now: at(now + 26))
        #expect(engine.roundShown(of: study) == 1)
    }

    @Test("stopping during a break goes back to ready and keeps the round")
    func stopBreak() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        _ = engine.advance(study, startsNextRound: true, now: at(25))
        engine.stopBreak(now: at(26))
        #expect(engine.stage == .ready)
        #expect(engine.roundsDone == 1)
    }

    @Test("buttons that belong to another stage do nothing")
    func wrongStage() {
        var engine = FocusEngine()
        engine.pause(now: at(0))
        engine.resume(now: at(0))
        engine.endEarly(now: at(0))
        engine.skipBreak(study, now: at(0))
        engine.stopBreak(now: at(0))
        #expect(engine == FocusEngine())
    }

    @Test("the count survives a short wait and starts over after one as long as a long break")
    func idleCount() {
        var (engine, now) = engine(after: 2)
        _ = engine.advance(study, startsNextRound: false, now: at(now + 14))
        #expect(engine.roundsDone == 2)
        _ = engine.advance(study, startsNextRound: false, now: at(now + 15))
        #expect(engine.roundsDone == 0)
    }

    @Test("start itself notices the count is stale")
    func startAfterIdling() {
        var (engine, now) = engine(after: 2)
        engine.start(study, now: at(now + 60))
        #expect(engine.roundShown(of: study) == 1)
    }

    @Test("asking for fewer rounds halfway makes the next break the long one")
    func roundsLowered() {
        var (engine, now) = engine(after: 3)
        var shorter = study
        shorter.rounds = 2
        #expect(engine.roundShown(of: shorter) == 2)
        engine.start(shorter, now: at(now))
        #expect(engine.roundShown(of: shorter) == 2)
        _ = engine.advance(shorter, startsNextRound: false, now: at(now + 25))
        #expect(engine.stage == .resting(Span(start: at(now + 25), minutes: 15), isLong: true))
    }

    @Test("minutes left are rounded up, so it never says zero")
    func minutesLeft() {
        var engine = FocusEngine()
        #expect(engine.minutesLeft(at: at(0)) == nil)
        engine.start(study, now: at(0))
        #expect(engine.minutesLeft(at: at(0)) == 25)
        #expect(engine.minutesLeft(at: at(0, 1)) == 25)
        #expect(engine.minutesLeft(at: at(1)) == 24)
        #expect(engine.minutesLeft(at: at(24, 50)) == 1)
        #expect(engine.minutesLeft(at: at(25, 1)) == 1)
        engine.pause(now: at(7))
        #expect(engine.minutesLeft(at: at(50)) == 18)
    }
}
