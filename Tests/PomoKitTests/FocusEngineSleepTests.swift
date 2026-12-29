import Foundation
@testable import PomoKit
import Testing

/// The Mac sleeps, the clock does not.
@Suite("Waking up late")
struct FocusEngineSleepTests {
    let study = Setup(name: "study")

    func focusing() -> FocusEngine {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        return engine
    }

    @Test("asleep past the round and the break: ready, and nobody is told")
    func pastEverything() {
        var engine = focusing()
        #expect(engine.advance(study, startsNextRound: false, now: at(180)) == nil)
        #expect(engine.stage == .ready)
        #expect(engine.roundsDone == 0)
    }

    @Test("asleep a little past the break: the round still counts")
    func justPastTheBreak() {
        var engine = focusing()
        #expect(engine.advance(study, startsNextRound: false, now: at(35)) == nil)
        #expect(engine.stage == .ready)
        #expect(engine.roundsDone == 1)
    }

    @Test("awake during the break: resting, announced only if it just began")
    func insideTheBreak() {
        var late = focusing()
        #expect(late.advance(study, startsNextRound: false, now: at(28)) == nil)
        #expect(late.stage == .resting(Span(start: at(25), minutes: 5), isLong: false))

        var prompt = focusing()
        #expect(prompt.advance(study, startsNextRound: false, now: at(25, 59)) != nil)
        var tooLate = focusing()
        #expect(tooLate.advance(study, startsNextRound: false, now: at(26, 1)) == nil)
    }

    @Test("a break noticed a minute late no longer starts the next round")
    func lateNextRound() {
        var prompt = focusing()
        #expect(prompt.advance(study, startsNextRound: true, now: at(30, 59)) != nil)
        #expect(prompt.isBlocking)
        var tooLate = focusing()
        #expect(tooLate.advance(study, startsNextRound: true, now: at(31, 1)) == nil)
        #expect(!tooLate.isBlocking)
    }

    @Test("a round never starts by itself in the past")
    func noRoundsWhileAsleep() {
        var engine = focusing()
        #expect(engine.advance(study, startsNextRound: true, now: at(180)) == nil)
        #expect(engine.stage == .ready)
        #expect(!engine.isBlocking)
    }

    @Test("the clock is put back during a round: it goes on, no crash, no early end")
    func clockPutBack() {
        var engine = focusing()
        #expect(engine.advance(study, startsNextRound: false, now: at(-60)) == nil)
        #expect(engine.isBlocking)
    }
}

@Suite("When to look again")
struct NextLookTests {
    let study = Setup(name: "study")

    @Test("ready: at the next whole minute, for the clock hands")
    func ready() {
        #expect(FocusEngine().nextLook(after: at(3, 20), setup: study) == at(4))
        #expect(FocusEngine().nextLook(after: at(3), setup: study) == at(4))
    }

    @Test("focusing: when the minutes left change, if that comes first")
    func focusing() {
        var engine = FocusEngine()
        engine.start(study, now: at(0, 40))
        #expect(engine.nextLook(after: at(3, 20), setup: study) == at(3, 40))
        #expect(engine.nextLook(after: at(3, 40), setup: study) == at(4))
    }

    @Test("focusing: exactly at the end")
    func theEnd() {
        var engine = FocusEngine()
        engine.start(study, now: at(0, 40))
        #expect(engine.nextLook(after: at(25, 10), setup: study) == at(25, 40))
    }

    @Test("ready with a count to forget: when it goes stale")
    func staleCount() {
        var engine = FocusEngine()
        engine.start(study, now: at(0, 30))
        _ = engine.advance(study, startsNextRound: false, now: at(25, 30))
        _ = engine.advance(study, startsNextRound: false, now: at(30, 30))
        #expect(engine.nextLook(after: at(45, 10), setup: study) == at(45, 30))
    }

    @Test("always in the future, whatever the stage and the second")
    func alwaysLater() {
        var focusing = FocusEngine()
        focusing.start(study, now: at(0, 13))
        var resting = focusing
        _ = resting.advance(study, startsNextRound: false, now: at(25, 13))
        var paused = focusing
        paused.pause(now: at(7))
        for engine in [FocusEngine(), focusing, resting, paused] {
            for second in stride(from: 0.0, through: 3600, by: 7.3) {
                let now = at(0, second)
                #expect(
                    engine.nextLook(after: now, setup: study) > now,
                    "\(engine.stage) \(second)"
                )
            }
        }
    }
}
