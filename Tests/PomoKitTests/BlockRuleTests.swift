import Foundation
@testable import PomoKit
import Testing

@Suite("What is blocked, and where to go back to")
struct BlockRuleTests {
    static func app(_ bundleID: String?) -> AppFacts {
        AppFacts(bundleID: bundleID, isRegular: true, isSystemPart: false, isPomo: false)
    }

    let obsidian = app("md.obsidian")
    let books = app("com.apple.iBooksX")
    let slack = app("com.tinyspeck.slackmacgap")
    let nameless = app(nil)
    let finder = AppFacts(
        bundleID: "com.apple.finder", isRegular: true, isSystemPart: true, isPomo: false
    )
    let raycast = AppFacts(
        bundleID: "com.raycast.macos", isRegular: false, isSystemPart: false, isPomo: false
    )
    let pomo = AppFacts(
        bundleID: "io.umamidata.pomo", isRegular: true, isSystemPart: false, isPomo: true
    )

    let study = Setup(name: "study", apps: [
        AppRef(bundleID: "md.obsidian", name: "Obsidian"),
        AppRef(bundleID: "com.apple.iBooksX", name: "Books"),
    ])
    let quiet = Setup(name: "quiet", mode: .except, apps: [
        AppRef(bundleID: "com.tinyspeck.slackmacgap", name: "Slack"),
    ])

    @Test("only these apps: everything else is blocked")
    func only() {
        #expect(!study.blocks(obsidian))
        #expect(!study.blocks(books))
        #expect(study.blocks(slack))
        #expect(study.blocks(nameless))
    }

    @Test("all but these apps: nothing else is blocked")
    func except() {
        #expect(quiet.blocks(slack))
        #expect(!quiet.blocks(obsidian))
        #expect(!quiet.blocks(nameless))
    }

    @Test("pomo, parts of macOS and apps without a Dock icon are never blocked")
    func neverBlocked() {
        #expect([pomo, finder, raycast].filter(study.blocks).isEmpty)
        let everyone = Setup(name: "x", mode: .except, apps: [
            AppRef(bundleID: "com.apple.finder", name: "Finder"),
            AppRef(bundleID: "com.raycast.macos", name: "Raycast"),
            AppRef(bundleID: "io.umamidata.pomo", name: "pomo"),
        ])
        #expect([pomo, finder, raycast].filter(everyone.blocks).isEmpty)
    }

    @Test("a setup with no apps blocks nothing", arguments: BlockMode.allCases)
    func emptyList(mode: BlockMode) {
        #expect(!Setup(name: "x", mode: mode).blocks(slack))
    }

    @Test("back to the allowed app used last")
    func homeIsTheLastAllowed() {
        let home = Home.choose(
            recent: [slack, obsidian, books], running: [books, obsidian, slack],
            setup: study
        )
        #expect(home == obsidian)
    }

    @Test("Finder counts as a place to go back to")
    func homeCanBeFinder() {
        let home = Home.choose(recent: [finder, obsidian], running: [obsidian], setup: study)
        #expect(home == finder)
    }

    @Test("with no history, the first of the setup's own apps that is running")
    func homeFollowsTheSetup() {
        let home = Home.choose(recent: [], running: [slack, books, obsidian], setup: study)
        #expect(home == obsidian)
        #expect(Home.choose(recent: [], running: [slack, books], setup: study) == books)
    }

    @Test("with no history and everything else allowed, any ordinary app will do")
    func homeInExceptMode() {
        let home = Home.choose(recent: [], running: [slack, finder, obsidian], setup: quiet)
        #expect(home == obsidian)
    }

    @Test("while nothing is blocked, home is simply the app used last")
    func homeOutsideARound() {
        #expect(Home.choose(recent: [slack, obsidian], running: [obsidian, slack], setup: nil) == slack)
        #expect(Home.choose(recent: [pomo, raycast], running: [finder, slack], setup: nil) == slack)
    }

    @Test("when no allowed app is running there is nowhere but Finder")
    func homeless() {
        #expect(Home.choose(recent: [slack, pomo, raycast], running: [slack], setup: study) == nil)
    }
}
