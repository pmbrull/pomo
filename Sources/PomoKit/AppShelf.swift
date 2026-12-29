import Foundation

/// The list of apps to choose from.
public enum AppShelf {
    /// `first` are the apps that were ticked when the list was opened. They are passed in, and not read
    /// from the setup, so a row stays where it is while somebody ticks it.
    public static func rows(
        installed: [AppRef],
        first: [AppRef],
        matching query: String
    ) -> [AppRef] {
        let wanted = query.trimmingCharacters(in: .whitespacesAndNewlines)
        var seen: Set<String> = []
        return (byName(first) + byName(installed)).filter { app in
            seen.insert(app.bundleID).inserted
                && (wanted.isEmpty || app.name.localizedStandardContains(wanted))
        }
    }

    private static func byName(_ apps: [AppRef]) -> [AppRef] {
        apps.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

public extension Setup {
    func has(_ app: AppRef) -> Bool {
        apps.contains { $0.bundleID == app.bundleID }
    }

    mutating func toggle(_ app: AppRef) {
        if has(app) {
            apps.removeAll { $0.bundleID == app.bundleID }
        } else {
            apps.append(app)
        }
    }
}
