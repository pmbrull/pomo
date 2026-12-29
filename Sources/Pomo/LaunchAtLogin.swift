import Foundation
import PomoKit
import ServiceManagement

/// The switch for opening at login. It writes and removes one file, and what went wrong is always said: a
/// switch that quietly does nothing is worse than none.
enum LaunchAtLogin {
    static var isOn: Bool {
        guard let item, let saved = try? Data(contentsOf: file(of: item)) else { return false }
        return item.matches(saved) && !isSwitchedOffInSystemSettings(item)
    }

    /// `nil` when it worked.
    static func set(_ wanted: Bool) -> String? {
        guard let item else { return "this only works from the app, not from the build folder" }
        let file = file(of: item)
        do {
            if wanted {
                try FileManager.default.createDirectory(
                    at: file.deletingLastPathComponent(), withIntermediateDirectories: true
                )
                try item.contents().write(to: file, options: .atomic)
            } else if FileManager.default.fileExists(atPath: file.path) {
                try FileManager.default.removeItem(at: file)
            }
        } catch {
            NSLog("pomo: open at login: %@", "\(error)")
            return "that did not work: \(error.localizedDescription.lowercased())"
        }
        guard wanted, isSwitchedOffInSystemSettings(item) else { return nil }
        return "macOS wants you to allow it first, in system settings, general, login items"
    }

    private static var item: LoginItem? {
        guard let label = Bundle.main.bundleIdentifier, let executable = Bundle.main.executablePath
        else { return nil }
        return LoginItem(label: label, executable: executable)
    }

    private static func file(of item: LoginItem) -> URL {
        URL.libraryDirectory.appending(path: "LaunchAgents").appending(path: item.fileName)
    }

    private static func isSwitchedOffInSystemSettings(_ item: LoginItem) -> Bool {
        SMAppService.statusForLegacyPlist(at: file(of: item)) == .requiresApproval
    }
}
