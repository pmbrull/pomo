import Foundation
@testable import PomoKit
import Testing

@Suite("Words")
struct WordingTests {
    /// `at(0)` is 22:13 UTC.
    static let utc = TimeZone(identifier: "UTC")!
    let clock = ClockText(locale: Locale(identifier: "ca_ES"), timeZone: utc)
    let study = Setup(name: "study", apps: [
        AppRef(bundleID: "md.obsidian", name: "Obsidian"),
        AppRef(bundleID: "com.apple.iBooksX", name: "Books"),
    ])

    func text(_ engine: FocusEngine, _ setup: Setup? = nil, now: Date) -> PanelText {
        engine.panelText(setup ?? study, now: now, clock: clock)
    }

    /// Focusing on the second round, started at minute 30.
    var secondRound: FocusEngine {
        var engine = FocusEngine()
        engine.start(study, now: at(0))
        _ = engine.advance(study, startsNextRound: false, now: at(25))
        _ = engine.advance(study, startsNextRound: false, now: at(30))
        engine.start(study, now: at(30))
        return engine
    }

    @Test("times follow the Mac's 12 or 24 hour setting, without am or pm")
    func times() {
        let morning = at(-13 * 60 - 8) // 09:05
        let afternoon = at(-9 * 60 - 6) // 13:07
        #expect(clock.string(morning) == "09:05")
        #expect(clock.string(afternoon) == "13:07")
        let american = ClockText(locale: Locale(identifier: "en_US"), timeZone: Self.utc)
        #expect(american.string(morning) == "09:05")
        #expect(american.string(afternoon) == "01:07")
    }

    @Test("ready")
    func ready() {
        #expect(text(FocusEngine(), now: at(0)) == PanelText(
            title: "study", rounds: "0/4", big: "25 min", small: "then 5 min break",
            apps: "only these two"
        ))
    }

    @Test("focusing")
    func focusing() {
        #expect(text(secondRound, now: at(37)) == PanelText(
            title: "study", rounds: "2/4", big: "18 min left", small: "then 5 min break",
            apps: "only these two open"
        ))
    }

    @Test("the menu bar clock, read aloud")
    func readAloud() {
        #expect(FocusEngine().spoken(at: at(0)) == "ready")
        var engine = secondRound
        #expect(engine.spoken(at: at(37)) == "18 minutes left")
        #expect(engine.spoken(at: at(54.5)) == "1 minute left")
        engine.pause(now: at(37))
        #expect(engine.spoken(at: at(40)) == "paused, 18 minutes left")
        engine.resume(now: at(40))
        _ = engine.advance(study, startsNextRound: false, now: at(60))
        #expect(engine.spoken(at: at(60)) == "break, 3 minutes left")
    }

    @Test("the round before the long break says so")
    func beforeTheLongBreak() {
        var once = study
        once.rounds = 1
        #expect(text(FocusEngine(), once, now: at(0)).small == "then 15 min break")
    }

    @Test("paused")
    func paused() {
        var engine = secondRound
        engine.pause(now: at(37))
        #expect(text(engine, now: at(60)) == PanelText(
            title: "study", rounds: "2/4", big: "18 min left", small: "paused",
            apps: "every app open"
        ))
    }

    @Test("break")
    func resting() {
        var engine = secondRound
        _ = engine.advance(study, startsNextRound: false, now: at(55))
        #expect(text(engine, now: at(57)) == PanelText(
            title: "break", rounds: "2/4", big: "3 min left", small: "study again at 23:13",
            apps: "every app open"
        ))
    }

    @Test("long break")
    func longBreak() {
        var once = study
        once.rounds = 1
        var engine = FocusEngine()
        engine.start(once, now: at(0))
        _ = engine.advance(once, startsNextRound: false, now: at(25))
        let shown = text(engine, once, now: at(25))
        #expect(shown.title == "long break")
        #expect(shown.big == "15 min left")
        #expect(shown.rounds == "1/1")
    }

    @Test("how the apps are counted", arguments: [
        (1, BlockMode.only, "only app1", "only app1 open"),
        (3, .only, "only these three", "only these three open"),
        (10, .only, "only these 10", "only these 10 open"),
        (1, .except, "all but app1", "all but app1"),
        (2, .except, "all but these two", "all but these two"),
        (0, .only, "choose the apps that stay open", "no apps chosen"),
        (0, .except, "choose the apps to hide", "no apps chosen"),
    ])
    func apps(count: Int, mode: BlockMode, ready: String, focusing: String) {
        let setup = Setup(name: "x", mode: mode, apps: (0 ..< count).map {
            AppRef(bundleID: "app.\($0)", name: "App\($0 + 1)")
        })
        var engine = FocusEngine()
        #expect(text(engine, setup, now: at(0)).apps == ready)
        engine.start(setup, now: at(0))
        #expect(text(engine, setup, now: at(0)).apps == focusing)
    }

    @Test("the card for a blocked app says when it opens")
    func bounceCard() {
        let card = CardText.bounce(app: "Slack", opens: at(25), clock: clock)
        #expect(card == CardText(title: "not yet", body: "slack opens at 22:38"))
    }

    @Test("a long app name is cut on that card, never the time, which is the point of it")
    func bounceCardWithALongName() {
        func body(_ app: String) -> String {
            CardText.bounce(app: app, opens: at(25), clock: clock).body
        }
        #expect(body("Google Chrome") == "google chrome opens at 22:38")
        #expect(body("Microsoft PowerPoint 25") == "microsoft powerpoint… opens at 22:38")
        #expect(body("Affinity Photo 2 Beta x") == "affinity photo 2 beta… opens at 22:38")
    }

    @Test("the cards for what happens by itself")
    func happeningCards() {
        func card(_ happening: Happening, _ setup: Setup? = nil) -> CardText {
            .happening(happening, setup: setup ?? study, clock: clock)
        }
        let five = Span(start: at(25), minutes: 5)
        let fifteen = Span(start: at(25), minutes: 15)
        #expect(card(.breakStarted(five, isLong: false))
            == CardText(title: "break", body: "5 min, every app open"))
        #expect(card(.breakStarted(fifteen, isLong: true))
            == CardText(title: "long break", body: "15 min, every app open"))
        #expect(card(.breakStarted(five, isLong: false), Setup(name: "x"))
            == CardText(title: "break", body: "5 min"))
        #expect(card(.breakEnded(at(30)))
            == CardText(title: "break’s over", body: "start when you’re ready"))
        #expect(card(.focusStarted(Span(start: at(30), minutes: 25)))
            == CardText(title: "study", body: "until 23:08"))
    }

    @Test("settings says in one sentence what a setup does")
    func rule() {
        let app = AppRef(bundleID: "md.obsidian", name: "Obsidian")
        #expect(Setup(name: "study", apps: [app])
            .ruleText == "every other app is hidden while you focus")
        #expect(Setup(name: "study", mode: .except, apps: [app]).ruleText
            == "ticked apps are hidden while you focus, the rest stay")
        #expect(Setup(name: "study").ruleText == "nothing ticked, so nothing is hidden")
        #expect(Setup(name: "study", mode: .except)
            .ruleText == "nothing ticked, so nothing is hidden")
    }
}
