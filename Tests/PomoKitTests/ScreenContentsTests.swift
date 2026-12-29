import Foundation
@testable import PomoKit
import Testing

/// The window lists here were read from a MacBook with a notch and a second display.
@Suite("What is on screen")
struct ScreenContentsTests {
    static let macBook = CGRect(x: 0, y: 0, width: 1512, height: 982)
    static let second = CGRect(x: -996, y: -1440, width: 3440, height: 1440)
    static let icons = -2_147_483_603
    static let chrome: Int32 = 1
    static let obsidian: Int32 = 2
    static let finder: Int32 = 3
    static let pomo: Int32 = 4

    static let iconsOnMacBook = WindowFacts(owner: finder, layer: icons, frame: macBook)
    static let iconsOnSecond = WindowFacts(owner: finder, layer: icons, frame: second)
    static let belowNotch = CGRect(x: 0, y: 33, width: 1512, height: 949)

    func contents(_ windows: WindowFacts...) -> ScreenContents {
        ScreenContents(
            windows: windows,
            displays: [Self.macBook, Self.second],
            iconLayer: Self.icons
        )
    }

    @Test("menus, invisible strips and tiny helper windows are nothing to see")
    func nothing() {
        let list = contents(
            WindowFacts(
                owner: Self.chrome,
                layer: 25,
                frame: CGRect(x: 900, y: 0, width: 300, height: 400)
            ),
            WindowFacts(
                owner: Self.chrome, layer: 0, alpha: 0, frame: CGRect(
                    x: 0,
                    y: 33,
                    width: 1512,
                    height: 32
                )
            ),
            WindowFacts(
                owner: Self.chrome,
                layer: 0,
                frame: CGRect(x: 0, y: 0, width: 1, height: 1)
            ),
            WindowFacts(owner: Self.obsidian, layer: 0, frame: Self.belowNotch)
        )
        #expect(list.showing(Self.chrome) == .nothing)
        #expect(list.showing(Self.obsidian) != .nothing)
    }

    @Test("an ordinary window on the desktop")
    func window() {
        let list = contents(
            WindowFacts(
                owner: Self.chrome,
                layer: 0,
                frame: CGRect(x: 100, y: 90, width: 900, height: 700)
            ),
            Self.iconsOnMacBook, Self.iconsOnSecond
        )
        #expect(list.showing(Self.chrome) == .window)
        #expect(list.fullScreen(Self.chrome).isEmpty)
    }

    @Test("full screen on either display, while the other one shows its desktop")
    func fullScreen() {
        let onSecond = contents(
            WindowFacts(owner: Self.chrome, layer: 0, frame: Self.second), Self.iconsOnMacBook
        )
        #expect(onSecond.showing(Self.chrome) == .fullScreen)
        #expect(onSecond.fullScreen(Self.chrome) == [Self.second])

        let nextToNotch = contents(
            WindowFacts(owner: Self.chrome, layer: 0, frame: Self.belowNotch),
            WindowFacts(
                owner: Self.obsidian,
                layer: 0,
                frame: CGRect(x: -687, y: -1362, width: 2758, height: 1332)
            ),
            Self.iconsOnSecond
        )
        #expect(nextToNotch.showing(Self.chrome) == .fullScreen)
        #expect(nextToNotch.fullScreen(Self.chrome) == [Self.belowNotch])
    }

    /// Same size, but covering it could cover the app somebody studies in.
    @Test("a window that fills the desktop is not full screen")
    func maximized() {
        let chrome = WindowFacts(owner: Self.chrome, layer: 0, frame: Self.belowNotch)
        #expect(contents(chrome, Self.iconsOnMacBook).showing(Self.chrome) == .window)

        // Finder's icons can be switched off. Another app's window is proof enough.
        let obsidian = WindowFacts(
            owner: Self.obsidian, layer: 0, frame: CGRect(x: 200, y: 100, width: 800, height: 600)
        )
        #expect(contents(obsidian, chrome).showing(Self.chrome) == .window)
    }

    @Test("half of a split screen is full screen, and only that half has to be covered")
    func splitView() {
        let left = CGRect(x: 0, y: 33, width: 752, height: 949)
        let right = CGRect(x: 760, y: 33, width: 752, height: 949)
        let list = contents(
            WindowFacts(owner: Self.chrome, layer: 0, frame: left),
            WindowFacts(owner: Self.obsidian, layer: 0, frame: right)
        )
        #expect(list.fullScreen(Self.chrome) == [left])
    }

    @Test("what pomo puts in front of it does not change what it is")
    func covered() {
        let list = contents(
            WindowFacts(owner: Self.pomo, layer: 3, frame: Self.second),
            WindowFacts(owner: Self.chrome, layer: 0, frame: Self.second)
        )
        #expect(list.showing(Self.chrome) == .fullScreen)
    }
}
