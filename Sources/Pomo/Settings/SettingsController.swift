import AppKit
import SwiftUI

@MainActor
final class SettingsController: NSObject, NSWindowDelegate {
    /// Closing the last window of a menu bar app leaves nobody with the keyboard.
    var onClose: () -> Void = {}
    /// Somebody went on with another app and left the window open.
    var onLeave: () -> Void = {}

    private let makeContent: () -> NSView
    private var window: NSWindow?

    init(makeContent: @escaping () -> NSView) {
        self.makeContent = makeContent
        super.init()
        NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onLeave() }
        }
    }

    var isInFront: Bool {
        window != nil && NSApp.isActive
    }

    func open() {
        let window = window ?? makeWindow()
        self.window = window
        // Without this the window opens behind the app that is in front.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_: Notification) {
        window = nil
        onClose()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: Metrics.settings),
            styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false
        )
        window.title = "pomo settings"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = makeContent()
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        // Nothing to type into until somebody clicks there, or the setup's name would start out selected.
        window.initialFirstResponder = nil
        return window
    }
}
