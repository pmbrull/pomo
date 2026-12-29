import Foundation

/// What the block rule needs to know about a running app.
public struct AppFacts: Equatable, Sendable {
    public let bundleID: String?
    /// Whether it has a Dock icon. Menu bar tools and background helpers do not.
    public let isRegular: Bool
    /// Whether it ships inside macOS itself, such as Finder or a password prompt.
    public let isSystemPart: Bool
    public let isPomo: Bool

    public init(bundleID: String?, isRegular: Bool, isSystemPart: Bool, isPomo: Bool) {
        self.bundleID = bundleID
        self.isRegular = isRegular
        self.isSystemPart = isSystemPart
        self.isPomo = isPomo
    }
}

public extension Setup {
    func blocks(_ app: AppFacts) -> Bool {
        // Hiding a password prompt or the Dock would break the Mac, not help anybody study.
        guard app.isRegular, !app.isSystemPart, !app.isPomo else { return false }
        // Read as "only these", an empty list would block every app there is.
        guard !apps.isEmpty else { return false }
        let isListed = apps.contains { $0.bundleID == app.bundleID }
        return mode == .only ? !isListed : isListed
    }
}

/// Where a bounced user lands, and where the keyboard goes when pomo's settings close.
public enum Home {
    /// `recent` is newest first, and `setup` is `nil` while nothing is blocked. The answer `nil` means no
    /// allowed app is running, which leaves Finder.
    public static func choose(
        recent: [AppFacts], running: [AppFacts], setup: Setup?
    ) -> AppFacts? {
        let isPlaceToBe = { (app: AppFacts) in
            app.isRegular && !app.isPomo && setup?.blocks(app) != true
        }
        if let last = recent.first(where: isPlaceToBe) {
            return last
        }

        let open = running.filter { isPlaceToBe($0) && !$0.isSystemPart }
        guard let setup, setup.mode == .only else { return open.first }
        return setup.apps.lazy
            .compactMap { wanted in open.first { $0.bundleID == wanted.bundleID } }
            .first ?? open.first
    }
}
