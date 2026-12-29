import Foundation
@testable import PomoKit
import Testing

@Suite("Bounce, step by step")
struct BounceTests {
    static let start = Date(timeIntervalSinceReferenceDate: 0)

    static let inFront = Sighting(showing: .window, isHidden: false, isInFront: true)
    static let visible = Sighting(showing: .window, isHidden: false)
    static let gone = Sighting(showing: .nothing, isHidden: true)
    static let stuck = Sighting(showing: .window, isHidden: true)
    static let fullScreen = Sighting(showing: .fullScreen, isHidden: true)

    /// Looks at `seen` once at each of the given seconds and returns the last answer.
    @discardableResult
    func look(_ chase: inout Chase, _ seen: Sighting, at seconds: TimeInterval...) -> BounceStep? {
        var step: BounceStep?
        for second in seconds {
            step = chase.next(seen, now: Self.start.addingTimeInterval(second))
        }
        return step
    }

    @Test("while it can be seen or is in front, push and look again soon")
    func push() {
        var chase = Chase()
        #expect(look(&chase, Self.inFront, at: 0) == .push(lookAgainIn: 0.05))
        #expect(look(&chase, Self.visible, at: 0.05) == .push(lookAgainIn: 0.05))
        let hiddenButInFront = Sighting(showing: .nothing, isHidden: true, isInFront: true)
        #expect(look(&chase, hiddenButInFront, at: 0.1) == .push(lookAgainIn: 0.05))
    }

    @Test("an app that will not go is pushed less often after a second")
    func slowDown() {
        var chase = Chase()
        #expect(look(&chase, Self.visible, at: 0, 2) == .push(lookAgainIn: 0.25))
    }

    @Test("after ten seconds of pushing it is left alone, and that is reported")
    func giveUp() {
        var chase = Chase()
        #expect(look(&chase, Self.visible, at: 0, 9.9) == .push(lookAgainIn: 0.25))
        #expect(look(&chase, Self.visible, at: 10) == .gaveUp)
    }

    @Test("an app that never says it is hidden but shows nothing is no failure")
    func nothingToSee() {
        var chase = Chase()
        let windowless = Sighting(showing: .nothing, isHidden: false)
        #expect(look(&chase, windowless, at: 0, 1.5) == .push(lookAgainIn: 0.25))
        #expect(look(&chase, windowless, at: 10) == .done)
    }

    @Test("once hidden it is watched for three seconds, because apps un-hide themselves")
    func watch() {
        var chase = Chase()
        #expect(look(&chase, Self.gone, at: 0.1) == .watch(lookAgainIn: 0.2))
        #expect(look(&chase, Self.gone, at: 2.9) == .watch(lookAgainIn: 0.2))
        #expect(look(&chase, Self.gone, at: 3.15) == .done)
    }

    @Test("coming back in between starts everything again")
    func comesBack() {
        var chase = Chase()
        look(&chase, Self.gone, at: 0.1, 2.5)
        #expect(look(&chase, Self.visible, at: 2.7) == .push(lookAgainIn: 0.05))
        #expect(look(&chase, Self.gone, at: 2.9, 5.5) == .watch(lookAgainIn: 0.2))
        #expect(look(&chase, Self.gone, at: 5.95) == .done)
    }

    @Test("an app still launching is watched until it has finished, up to a minute")
    func launching() {
        var chase = Chase()
        let launching = Sighting(showing: .nothing, isHidden: true, isLaunching: true)
        #expect(look(&chase, launching, at: 0, 20) == .watch(lookAgainIn: 0.2))
        #expect(look(&chase, launching, at: 60) == .done)
    }

    @Test("a slow launch does not use up the patience for pushing")
    func lateWindow() {
        var chase = Chase()
        let late = Sighting(showing: .window, isHidden: false, isLaunching: true)
        #expect(look(&chase, late, at: 0, 15) == .push(lookAgainIn: 0.25))
    }

    /// Measured: when an app is hidden just before its first window opens, macOS calls it hidden with the
    /// window in plain sight, and hiding it again does nothing.
    @Test("called hidden but still on screen: un-hide it, then push again")
    func stuck() {
        var chase = Chase()
        #expect(look(&chase, Self.stuck, at: 0.1) == .watch(lookAgainIn: 0.05))
        #expect(look(&chase, Self.stuck, at: 0.2) == .watch(lookAgainIn: 0.05))
        #expect(look(&chase, Self.stuck, at: 0.26) == .unhide(lookAgainIn: 0.05))
        #expect(look(&chase, Self.visible, at: 0.31) == .push(lookAgainIn: 0.05))
        #expect(look(&chase, Self.gone, at: 0.36) == .watch(lookAgainIn: 0.2))
    }

    @Test("a window that takes a moment to go is not mistaken for a stuck one")
    func slowToGo() {
        var chase = Chase()
        look(&chase, Self.stuck, at: 0.05, 0.1)
        #expect(look(&chase, Self.gone, at: 0.15) == .watch(lookAgainIn: 0.2))
        #expect(look(&chase, Self.stuck, at: 0.35) == .watch(lookAgainIn: 0.05))
    }

    /// Never covered: on an ordinary desktop there may be an allowed app right next to it.
    @Test("an ordinary window that is still there after six un-hides is left alone, and reported")
    func hopeless() {
        var chase = Chase()
        var now: TimeInterval = 0
        for _ in 1 ... 6 {
            look(&chase, Self.stuck, at: now)
            #expect(look(&chase, Self.stuck, at: now + 0.2) == .unhide(lookAgainIn: 0.05))
            look(&chase, Self.visible, at: now + 0.25)
            now += 0.3
        }
        look(&chase, Self.stuck, at: now)
        #expect(look(&chase, Self.stuck, at: now + 0.2) == .gaveUp)
    }

    /// Measured: hiding has no effect in full screen, and with two displays, going back to an app on the
    /// other one leaves it in plain sight.
    @Test("full screen is covered, after giving macOS time to move away by itself")
    func fullScreen() {
        var chase = Chase()
        #expect(look(&chase, Self.fullScreen, at: 0.05) == .watch(lookAgainIn: 0.05))
        #expect(look(&chase, Self.fullScreen, at: 0.3) == .watch(lookAgainIn: 0.05))
        #expect(look(&chase, Self.fullScreen, at: 0.4) == .cover(lookAgainIn: 0.25))
    }

    @Test("it stays covered for as long as it is there, a whole round if need be")
    func staysCovered() {
        var chase = Chase()
        look(&chase, Self.fullScreen, at: 0, 0.4)
        #expect(look(&chase, Self.fullScreen, at: 1500) == .cover(lookAgainIn: 0.25))
        #expect(look(&chase, Self.gone, at: 1501) == .watch(lookAgainIn: 0.2))
        #expect(look(&chase, Self.gone, at: 1505) == .done)
    }

    @Test("showing itself after a long time under cover gets it pushed, not given up on")
    func patienceStartsAgain() {
        var chase = Chase()
        look(&chase, Self.fullScreen, at: 0, 0.4, 600)
        #expect(look(&chase, Self.visible, at: 601) == .push(lookAgainIn: 0.05))
    }
}
