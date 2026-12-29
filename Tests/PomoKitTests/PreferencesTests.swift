import Foundation
@testable import PomoKit
import Testing

@Suite("Preferences")
struct PreferencesTests {
    /// Not everybody who installs pomo has the same apps, so it guesses none.
    @Test("first launch has a study setup with nothing chosen, which hides nothing")
    func firstLaunch() {
        let preferences = Preferences()
        #expect(preferences.setups.count == 1)
        #expect(preferences.current.name == "study")
        #expect(preferences.current.mode == .only)
        #expect(preferences.current.apps.isEmpty)
        #expect(!preferences.current.blocks(BlockRuleTests.app("com.tinyspeck.slackmacgap")))
        #expect(preferences.chimes)
        #expect(!preferences.startsNextRound)
    }

    @Test("what is saved comes back the same")
    func roundTrip() throws {
        var preferences = Preferences()
        preferences.add()
        preferences.chimes = false
        preferences.startsNextRound = true
        preferences.current.mode = .except
        let data = try JSONEncoder().encode(preferences)
        #expect(try JSONDecoder().decode(Preferences.self, from: data) == preferences)
    }

    @Test("a file missing everything still opens with usable values")
    func decodesEmptyObject() throws {
        let preferences = try JSONDecoder().decode(Preferences.self, from: Data("{}".utf8))
        #expect(preferences.setups.count == 1)
        #expect(preferences.current.name == "study")
        #expect(preferences.chimes)
        #expect(!preferences.startsNextRound)
    }

    @Test("no setups, or a chosen one that is gone, falls back to one that exists")
    func decodesBrokenChoices() throws {
        let none = try JSONDecoder().decode(Preferences.self, from: Data(#"{"setups":[]}"#.utf8))
        #expect(none.setups.count == 1)

        var json = try #require(
            JSONSerialization.jsonObject(
                with: JSONEncoder().encode(Preferences())
            ) as? [String: Any]
        )
        json["currentID"] = UUID().uuidString
        let lost = try JSONDecoder().decode(
            Preferences.self, from: JSONSerialization.data(withJSONObject: json)
        )
        #expect(lost.current == lost.setups[0])
    }

    @Test("a new setup does not take over from the one in use")
    func add() {
        var preferences = Preferences()
        let study = preferences.currentID
        let fresh = preferences.add()
        #expect(preferences.setups.map(\.name) == ["study", "new setup"])
        #expect(preferences.setups.last?.id == fresh)
        #expect(preferences.currentID == study)
    }

    @Test("removing the chosen setup chooses its neighbour, and the last one stays")
    func remove() {
        var preferences = Preferences()
        let first = preferences.currentID
        let second = preferences.add()
        preferences.select(second)
        preferences.remove(second)
        #expect(preferences.currentID == first)
        preferences.remove(first)
        #expect(preferences.setups.map(\.id) == [first])
    }

    @Test("removing another setup leaves the choice alone")
    func removeOther() {
        var preferences = Preferences()
        let first = preferences.currentID
        let second = preferences.add()
        preferences.select(second)
        preferences.remove(first)
        #expect(preferences.currentID == second)
        #expect(preferences.setups.map(\.id) == [second])
    }

    @Test("updating and selecting work by id, and ignore ids that are not there")
    func updateAndSelect() {
        var preferences = Preferences()
        let first = preferences.currentID
        let second = preferences.add()
        var renamed = preferences.setups[0]
        renamed.name = "writing"
        preferences.update(renamed)
        #expect(preferences.setups.map(\.name) == ["writing", "new setup"])
        preferences.select(first)
        #expect(preferences.current.name == "writing")
        preferences.select(UUID())
        #expect(preferences.currentID == first)
        preferences.update(Setup(name: "stranger"))
        #expect(preferences.setups.map(\.id) == [first, second])
    }
}
