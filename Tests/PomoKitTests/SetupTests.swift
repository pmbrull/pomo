import Foundation
@testable import PomoKit
import Testing

@Suite("Setup")
struct SetupTests {
    @Test("a new setup has the classic lengths")
    func defaults() {
        let setup = Setup(name: "study")
        #expect(setup.focusMinutes == 25)
        #expect(setup.breakMinutes == 5)
        #expect(setup.longBreakMinutes == 15)
        #expect(setup.rounds == 4)
        #expect(setup.mode == .only)
        #expect(setup.apps.isEmpty)
    }

    @Test("lengths outside what the clock can show are pulled back in", arguments: [
        (90, 60), (60, 60), (5, 5), (1, 5), (-3, 5),
    ])
    func focusIsClamped(asked: Int, kept: Int) {
        #expect(Setup(name: "x", focusMinutes: asked).focusMinutes == kept)
        var changed = Setup(name: "x")
        changed.focusMinutes = asked
        #expect(changed.focusMinutes == kept)
    }

    @Test("breaks and rounds are held to their ranges too")
    func theRestIsClamped() {
        let low = Setup(name: "x", breakMinutes: 0, longBreakMinutes: 0, rounds: 0)
        #expect(low.breakMinutes == 1)
        #expect(low.longBreakMinutes == 5)
        #expect(low.rounds == 1)
        let high = Setup(name: "x", breakMinutes: 99, longBreakMinutes: 99, rounds: 99)
        #expect(high.breakMinutes == 30)
        #expect(high.longBreakMinutes == 60)
        #expect(high.rounds == 8)
    }

    @Test("numbers edited by hand in the saved file are held to the ranges")
    func decodingClamps() throws {
        var json = try #require(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(Setup(name: "x")))
                as? [String: Any]
        )
        json["focusMinutes"] = 9000
        let decoded = try JSONDecoder().decode(
            Setup.self, from: JSONSerialization.data(withJSONObject: json)
        )
        #expect(decoded.focusMinutes == 60)
    }

    @Test("a name is kept short enough for the panel, and never shown empty")
    func name() {
        var setup = Setup(name: "study")
        #expect(setup.title == "study")
        setup.name = "a name that is far too long"
        #expect(setup.name == "a name that is far t")
        setup.name = "  "
        #expect(setup.title == "focus")
        #expect(Setup(name: "a name that is far too long").name.count == 20)
    }
}
