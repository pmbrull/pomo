import Foundation
@testable import PomoKit
import Testing

@Suite("The list of apps to choose from")
struct AppShelfTests {
    static let obsidian = AppRef(bundleID: "md.obsidian", name: "Obsidian")
    static let books = AppRef(bundleID: "com.apple.iBooksX", name: "Books")
    static let slack = AppRef(bundleID: "com.tinyspeck.slackmacgap", name: "Slack")
    static let iterm = AppRef(bundleID: "com.googlecode.iterm2", name: "iTerm")
    static let cafe = AppRef(bundleID: "test.cafe", name: "Cafè")

    func names(
        _ installed: [AppRef],
        first: [AppRef] = [],
        matching query: String = ""
    ) -> [String] {
        AppShelf.rows(installed: installed, first: first, matching: query).map(\.name)
    }

    @Test("the chosen apps come first, both groups by name, whatever the capitals")
    func order() {
        let installed = [Self.slack, Self.obsidian, Self.iterm, Self.books]
        #expect(names(installed) == ["Books", "iTerm", "Obsidian", "Slack"])
        #expect(names(installed, first: [Self.slack, Self.obsidian])
            == ["Obsidian", "Slack", "Books", "iTerm"])
    }

    @Test("a chosen app that was removed from the Mac can still be found and unticked")
    func removed() {
        #expect(names([Self.slack], first: [Self.obsidian]) == ["Obsidian", "Slack"])
    }

    @Test("an app found in two places is listed once")
    func twice() {
        let copy = AppRef(bundleID: "md.obsidian", name: "Obsidian copy")
        #expect(names([Self.obsidian, copy]) == ["Obsidian"])
        #expect(names([copy], first: [Self.obsidian]) == ["Obsidian"])
    }

    @Test("an app that calls itself something else while it runs is found by both names")
    func twoNames() {
        let onDisk = AppRef(bundleID: "com.microsoft.VSCode", name: "Visual Studio Code")
        let running = AppRef(bundleID: "com.microsoft.VSCode", name: "Code")
        #expect(names([running, onDisk]) == ["Code"])
        #expect(names([running, onDisk], matching: "visual") == ["Visual Studio Code"])
        #expect(names([onDisk], first: [running], matching: "visual") == ["Visual Studio Code"])
        #expect(names([running, onDisk], matching: "code") == ["Code"])
    }

    @Test("search looks anywhere in the name and ignores capitals, accents and stray spaces")
    func search() {
        let installed = [Self.cafe, Self.obsidian, Self.books]
        #expect(names(installed, matching: "OOK") == ["Books"])
        #expect(names(installed, matching: " cafe ") == ["Cafè"])
        #expect(names(installed, matching: "zzz").isEmpty)
        #expect(names(installed, first: [Self.obsidian], matching: "o") == ["Obsidian", "Books"])
    }

    @Test("ticking adds an app at the end, unticking takes it away")
    func toggle() {
        var setup = Setup(name: "study", apps: [Self.obsidian])
        #expect(setup.has(Self.obsidian))
        #expect(!setup.has(Self.slack))
        setup.toggle(Self.slack)
        #expect(setup.apps == [Self.obsidian, Self.slack])
        setup.toggle(AppRef(bundleID: "md.obsidian", name: "Obsidian 2"))
        #expect(setup.apps == [Self.slack])
    }
}
