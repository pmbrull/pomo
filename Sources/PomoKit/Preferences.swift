import Foundation

/// Everything the user can change, saved as one value.
public struct Preferences: Codable, Equatable, Sendable {
    /// Never empty: there is always something for the start button to start.
    public private(set) var setups: [Setup]
    public private(set) var currentID: UUID
    public var chimes: Bool
    public var startsNextRound: Bool

    private init(setups: [Setup], currentID: UUID?, chimes: Bool, startsNextRound: Bool) {
        let kept = setups.isEmpty ? [Setup(name: "study")] : setups
        self.setups = kept
        self.currentID = kept.first { $0.id == currentID }?.id ?? kept[0].id
        self.chimes = chimes
        self.startsNextRound = startsNextRound
    }

    /// What everybody starts with. No app is chosen, because everybody has different ones, and until some
    /// are,
    /// nothing is hidden.
    public init() {
        self.init(setups: [], currentID: nil, chimes: true, startsNextRound: false)
    }

    public init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            setups: saved.decodeIfPresent([Setup].self, forKey: .setups) ?? [],
            currentID: saved.decodeIfPresent(UUID.self, forKey: .currentID),
            chimes: saved.decodeIfPresent(Bool.self, forKey: .chimes) ?? true,
            startsNextRound: saved.decodeIfPresent(Bool.self, forKey: .startsNextRound) ?? false
        )
    }

    public var current: Setup {
        get { setups.first { $0.id == currentID } ?? setups[0] }
        set { update(newValue) }
    }

    public mutating func select(_ id: UUID) {
        guard setups.contains(where: { $0.id == id }) else { return }
        currentID = id
    }

    /// Leaves the choice alone, because a round may be running with the current one.
    @discardableResult
    public mutating func add() -> UUID {
        let fresh = Setup(name: "new setup")
        setups.append(fresh)
        return fresh.id
    }

    public mutating func update(_ setup: Setup) {
        guard let index = setups.firstIndex(where: { $0.id == setup.id }) else { return }
        setups[index] = setup
    }

    public mutating func remove(_ id: UUID) {
        guard setups.count > 1, let index = setups.firstIndex(where: { $0.id == id }) else {
            return
        }
        setups.remove(at: index)
        if currentID == id {
            currentID = setups[Swift.min(index, setups.count - 1)].id
        }
    }
}
