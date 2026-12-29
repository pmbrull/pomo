import AppKit
import PomoKit

extension AppFacts {
    init(_ app: NSRunningApplication) {
        let path = app.bundleURL?.path ?? app.executableURL?.path ?? ""
        self.init(
            bundleID: app.bundleIdentifier,
            isRegular: app.activationPolicy == .regular,
            isSystemPart: path.hasPrefix("/System/Library/"),
            isPomo: app.processIdentifier == ProcessInfo.processInfo.processIdentifier
        )
    }
}
