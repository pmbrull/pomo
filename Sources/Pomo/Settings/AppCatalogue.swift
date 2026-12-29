import AppKit
import PomoKit
import UniformTypeIdentifiers

/// The apps on this Mac that somebody could want to allow or block.
@MainActor
enum AppCatalogue {
    /// What is installed in the usual folders, and whatever is running from anywhere else.
    static func all() async -> [AppRef] {
        let running = NSWorkspace.shared.runningApplications.compactMap { app -> AppRef? in
            let facts = AppFacts(app)
            guard facts.isRegular, !facts.isSystemPart, !facts.isPomo else { return nil }
            return app.bundleIdentifier.map { AppRef(bundleID: $0, name: app.localizedName ?? $0) }
        }
        // Opening every app's Info.plist takes a moment, too long for the main thread.
        return await Task.detached(priority: .userInitiated) { installed() }.value + running
    }

    /// For an app that is somewhere else and not running.
    static func pick() -> AppRef? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = FileManager.default.urls(
            for: .applicationDirectory,
            in: .localDomainMask
        ).first
        panel.prompt = "choose"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return app(at: url)
    }

    private nonisolated static func installed() -> [AppRef] {
        FileManager.default.urls(
            for: .applicationDirectory, in: [.userDomainMask, .localDomainMask, .systemDomainMask]
        )
        .flatMap(contents)
        // One level down as well, for Utilities and the folders some makers put their apps in.
        .flatMap {
            $0.pathExtension == "app" ? [$0] : contents(of: $0)
                .filter { $0.pathExtension == "app" }
        }
        .compactMap(app)
    }

    private nonisolated static func contents(of folder: URL) -> [URL] {
        // Not every one of these folders exists, and files are no folders: then there is nothing in it.
        (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles
        )) ?? []
    }

    private nonisolated static func app(at url: URL) -> AppRef? {
        guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier,
              id != Bundle.main.bundleIdentifier,
              // No Dock icon, and never blocked.
              !isSet("LSUIElement", in: bundle), !isSet("LSBackgroundOnly", in: bundle)
        else { return nil }
        let name = FileManager.default.displayName(atPath: url.path)
        return AppRef(bundleID: id, name: name.hasSuffix(".app") ? String(name.dropLast(4)) : name)
    }

    private nonisolated static func isSet(_ key: String, in bundle: Bundle) -> Bool {
        let value = bundle.object(forInfoDictionaryKey: key)
        return (value as? NSNumber)?.boolValue ?? (value as? NSString)?.boolValue ?? false
    }
}
