import Foundation

/// An app somebody chose, with the name it had then, so it can still be shown after it is removed.
public struct AppRef: Codable, Hashable, Sendable, Identifiable {
    public let bundleID: String
    public let name: String

    public var id: String {
        bundleID
    }

    public init(bundleID: String, name: String) {
        self.bundleID = bundleID
        self.name = name
    }
}

public enum BlockMode: String, Codable, Sendable, CaseIterable {
    /// Everything is blocked except the chosen apps.
    case only
    /// Nothing is blocked except the chosen apps.
    case except
}

public enum Limits {
    /// The clock face holds one hour, so a round cannot be longer than that.
    public static let focus = 5 ... 60
    public static let focusStep = 5
    public static let rest = 1 ... 30
    public static let longRest = 5 ... 60
    public static let rounds = 1 ... 8
    /// What fits on one line of the panel together with a time.
    public static let nameLength = 20
}

/// A named set of apps with its own lengths, for example "study".
public struct Setup: Codable, Equatable, Sendable, Identifiable {
    public let id: UUID
    public var name: String {
        didSet { name = String(name.prefix(Limits.nameLength)) }
    }

    public var mode: BlockMode
    public var apps: [AppRef]
    public var focusMinutes: Int {
        didSet { focusMinutes = Limits.focus.nearest(focusMinutes) }
    }

    public var breakMinutes: Int {
        didSet { breakMinutes = Limits.rest.nearest(breakMinutes) }
    }

    public var longBreakMinutes: Int {
        didSet { longBreakMinutes = Limits.longRest.nearest(longBreakMinutes) }
    }

    /// The name to show. Somebody can clear the field, and " again at 17:15" is no sentence.
    public var title: String {
        name.allSatisfy(\.isWhitespace) ? "focus" : name
    }

    /// How many rounds until the long break.
    public var rounds: Int {
        didSet { rounds = Limits.rounds.nearest(rounds) }
    }

    public init(
        id: UUID = UUID(),
        name: String,
        mode: BlockMode = .only,
        apps: [AppRef] = [],
        focusMinutes: Int = 25,
        breakMinutes: Int = 5,
        longBreakMinutes: Int = 15,
        rounds: Int = 4
    ) {
        self.id = id
        self.name = String(name.prefix(Limits.nameLength))
        self.mode = mode
        self.apps = apps
        self.focusMinutes = Limits.focus.nearest(focusMinutes)
        self.breakMinutes = Limits.rest.nearest(breakMinutes)
        self.longBreakMinutes = Limits.longRest.nearest(longBreakMinutes)
        self.rounds = Limits.rounds.nearest(rounds)
    }

    public init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        let usual = Setup(name: "study")
        try self.init(
            id: saved.decodeIfPresent(UUID.self, forKey: .id) ?? usual.id,
            name: saved.decodeIfPresent(String.self, forKey: .name) ?? usual.name,
            mode: saved.decodeIfPresent(BlockMode.self, forKey: .mode) ?? usual.mode,
            apps: saved.decodeIfPresent([AppRef].self, forKey: .apps) ?? usual.apps,
            focusMinutes: saved.decodeIfPresent(Int.self, forKey: .focusMinutes)
                ?? usual.focusMinutes,
            breakMinutes: saved.decodeIfPresent(Int.self, forKey: .breakMinutes)
                ?? usual.breakMinutes,
            longBreakMinutes: saved.decodeIfPresent(Int.self, forKey: .longBreakMinutes)
                ?? usual.longBreakMinutes,
            rounds: saved.decodeIfPresent(Int.self, forKey: .rounds) ?? usual.rounds
        )
    }
}

extension ClosedRange<Int> {
    func nearest(_ value: Int) -> Int {
        Swift.min(Swift.max(value, lowerBound), upperBound)
    }
}
