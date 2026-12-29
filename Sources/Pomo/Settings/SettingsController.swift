import AppKit
import SwiftUI

@MainActor
final class SettingsController: NSObject, NSWindowDelegate {
    private let makeContent: () -> NSView
    private var window: NSWindow?
    /// Closing the last window of a menu bar app leaves nobody with the keyboard, so it goes back.
    private var cameFrom: NSRunningApplication?

    init(makeContent: @escaping () -> NSView) {
        self.makeContent = makeContent
    }

    func open() {
        let front = NSWorkspace.shared.frontmostApplication
        if front != .current {
            cameFrom = front
        }
        let window = window ?? makeWindow()
        self.window = window
        // Without this the window opens behind the app that is in front.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_: Notification) {
        window = nil
        cameFrom?.activate()
        cameFrom = nil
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
