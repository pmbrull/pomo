import Foundation
import PomoKit

/// Keeps the preferences between launches, as one value in the user defaults.
struct PreferencesStore {
    static let appID = "io.umamidata.pomo"
    private static let key = "preferences"
    private static let unreadableKey = "preferences.unreadable"

    private let defaults: UserDefaults

    init() {
        // Run from the build folder there is no bundle, and the doctor should still read what the installed
        // app reads.
        let isBundled = Bundle.main.bundleIdentifier != nil
        defaults = isBundled ? .standard : UserDefaults(suiteName: Self.appID) ?? .standard
    }

    var isFirstLaunch: Bool {
        defaults.data(forKey: Self.key) == nil
    }

    func load() -> Preferences {
        guard let data = defaults.data(forKey: Self.key) else { return Preferences() }
        do {
            return try JSONDecoder().decode(Preferences.self, from: data)
        } catch {
            // Kept, because the next save would otherwise overwrite somebody's setups for good.
            defaults.set(data, forKey: Self.unreadableKey)
            NSLog("pomo: saved preferences could not be read, starting over: %@", "\(error)")
            return Preferences()
        }
    }

    func save(_ preferences: Preferences) {
        do {
            try defaults.set(JSONEncoder().encode(preferences), forKey: Self.key)
        } catch {
            NSLog("pomo: could not save preferences: %@", "\(error)")
        }
    }
}
