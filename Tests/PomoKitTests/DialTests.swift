import CoreGraphics
import Foundation
@testable import PomoKit
import Testing

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

/// A time of day, in UTC.
private func clock(_ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    utc.date(from: DateComponents(
        year: 2026, month: 12, day: 29, hour: hour, minute: minute, second: second
    ))!
}

@Suite("Clock geometry")
struct DialTests {
    let dial = Dial(calendar: utc)

    func isNear(_ a: CGPoint, _ b: CGPoint) -> Bool {
        hypot(a.x - b.x, a.y - b.y) < 0.01
    }

    @Test("hands point where a real clock's do")
    func hands() {
        #expect(dial.minuteDegrees(clock(12, 15)) == 90)
        #expect(dial.minuteDegrees(clock(12, 15, 30)) == 93)
        #expect(dial.hourDegrees(clock(15, 30)) == 105)
        #expect(dial.hourDegrees(clock(0, 0)) == 0)
    }

    @Test("a time zone half an hour off moves the minute hand")
    func halfHourZone() throws {
        var india = utc
        india.timeZone = try #require(TimeZone(identifier: "Asia/Kolkata"))
        #expect(Dial(calendar: india).minuteDegrees(clock(12, 15)) == 270)
    }

    @Test("zero degrees is twelve o'clock and they grow clockwise")
    func points() {
        #expect(isNear(Dial.point(at: 0, radius: 86), CGPoint(x: 150, y: 37)))
        #expect(isNear(Dial.point(at: 90, radius: 86), CGPoint(x: 236, y: 123)))
        #expect(isNear(Dial.point(at: 180, radius: 86), CGPoint(x: 150, y: 209)))
    }

    @Test("dragging lands on 5 minute steps", arguments: [(40, 40), (41, 40), (43, 45), (12, 10)])
    func drag(pointer: Int, length: Int) {
        let to = Dial.point(at: Double(pointer) * 6, radius: 90)
        #expect(dial.minutes(draggedTo: to, start: clock(12, 0), current: 25) == length)
    }

    @Test("the length is counted from the start marker, across the hour")
    func dragAcrossTheHour() {
        let to = Dial.point(at: 15 * 6, radius: 90)
        #expect(dial.minutes(draggedTo: to, start: clock(12, 45), current: 25) == 30)
    }

    @Test("dragging past the start marker stops instead of jumping to the other end")
    func dragPastTheStart() {
        let after = Dial.point(at: 2 * 6, radius: 90)
        #expect(dial.minutes(draggedTo: after, start: clock(12, 0), current: 60) == 60)
        let before = Dial.point(at: 57 * 6, radius: 90)
        #expect(dial.minutes(draggedTo: before, start: clock(12, 0), current: 5) == 5)
        #expect(dial.minutes(draggedTo: before, start: clock(12, 0), current: 55) == 55)
    }

    @Test("time labels keep apart when the markers are close, on either side")
    func labels() {
        let usual = Dial.labelDegrees(start: 90, end: 240)
        #expect(usual.start == 90)
        #expect(usual.end == 240)
        let five = Dial.labelDegrees(start: 0, end: 30)
        #expect(five.start == 0)
        #expect(five.end == 30)
        let one = Dial.labelDegrees(start: 90, end: 96)
        #expect(one.start == 78)
        #expect(one.end == 108)
        let hour = Dial.labelDegrees(start: 90, end: 450)
        #expect(hour.start == 105)
        #expect(hour.end == 435)
    }
}

@Suite("What the clock shows")
struct DialFaceTests {
    let study = Setup(name: "study")

    @Test("ready: a plan from now, with the end marker to drag")
    func ready() {
        let face = FocusEngine().face(study, now: at(3))
        #expect(face.span == Span(start: at(3), minutes: 25))
        #expect(face.isPlanned)
        #expect(face.isDraggable)
        #expect(face.tone == .focus)
        #expect(face.breakAfter == 5)
    }

    @Test("focusing: fixed, with the break to come")
    func focusing() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        let face = engine.face(study, now: at(7))
        #expect(face.span == Span(start: at(0), minutes: 25))
        #expect(!face.isPlanned)
        #expect(!face.isDraggable)
        #expect(face.breakAfter == 5)
    }

    @Test("the last round of the set announces the long break")
    func lastRound() {
        var once = study
        once.rounds = 1
        #expect(FocusEngine().face(once, now: at(0)).breakAfter == 15)
    }

    @Test("paused: what is left, sliding along with the time")
    func paused() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        engine.pause(now: at(7))
        let face = engine.face(study, now: at(30))
        #expect(face.span == Span(start: at(30), seconds: 18 * 60))
        #expect(face.isPlanned)
        #expect(!face.isDraggable)
    }

    @Test("break: green, nothing after it")
    func resting() {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        _ = engine.advance(study, startsNextRound: false, now: at(25))
        let face = engine.face(study, now: at(27))
        #expect(face.span == Span(start: at(25), minutes: 5))
        #expect(face.tone == .rest)
        #expect(face.breakAfter == 0)
        #expect(!face.isPlanned)
    }

    @Test("arcs: behind the hand, ahead of it, and the break")
    func arcs() {
        var engine = FocusEngine()
        engine.start(study, now: clock(12, 30))
        let arcs = engine.face(study, now: clock(12, 40)).arcs(on: Dial(calendar: utc))
        #expect(arcs.start == 180)
        #expect(arcs.now == 240)
        #expect(arcs.end == 330)
        #expect(arcs.breakEnd == 360)
    }

    @Test("arcs never run outside the slice")
    func arcsAreHeld() {
        var engine = FocusEngine()
        engine.start(study, now: clock(12, 30))
        let dial = Dial(calendar: utc)
        #expect(engine.face(study, now: clock(12, 56)).arcs(on: dial).now == 330)
        #expect(engine.face(study, now: clock(12, 29)).arcs(on: dial).now == 180)
    }
}
