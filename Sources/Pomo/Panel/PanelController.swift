import AppKit
import SwiftUI

/// Opens the panel under the menu bar clock and closes it again.
///
/// Not SwiftUI's `MenuBarExtra`: that window's background and corners belong to the system, and the
/// approved look needs its own (ADR-0003).
@MainActor
final class PanelController {
    var onOpenOrClose: (Bool) -> Void = { _ in }
    /// Arrow keys, as steps of the round length.
    var onNudge: (Int) -> Void = { _ in }

    private let makeContent: () -> NSView
    private var panel: ClockPanel?
    private var watchers: [Any] = []
    private var closedByClickAt: Date?

    init(makeContent: @escaping () -> NSView) {
        self.makeContent = makeContent
    }

    func toggle(below button: NSStatusBarButton?) {
        if panel != nil {
            return close()
        }
        // Pressing the menu bar clock also counts as a click outside the panel. That click has just closed
        // it, and opening it again here would make it impossible to close.
        if let closedByClickAt, Date().timeIntervalSince(closedByClickAt) < 0.3 {
            return
        }
        open(below: button)
    }

    func open(below button: NSStatusBarButton?) {
        guard panel == nil, let screen = button?.window?.screen ?? NSScreen.main else { return }
        let panel = ClockPanel(size: Metrics.panel)
        panel.contentView = makeContent()
        panel.onCancel = { [weak self] in self?.close() }
        panel.onNudge = { [weak self] in self?.onNudge($0) }
        panel.setFrameOrigin(Self.origin(
            under: button?.window?.frame, in: screen.visibleFrame, size: Metrics.panel
        ))
        panel.makeKeyAndOrderFront(nil)
        self.panel = panel
        watchForLeaving()
        onOpenOrClose(true)
    }

    func close() {
        guard let panel else { return }
        self.panel = nil
        for watcher in watchers {
            NSEvent.removeMonitor(watcher)
        }
        watchers = []
        panel.orderOut(nil)
        // Without its content the clock stops ticking while nobody looks.
        panel.contentView = nil
        onOpenOrClose(false)
    }

    private func watchForLeaving() {
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let watcher = NSEvent.addGlobalMonitorForEvents(
            matching: clicks,
            handler: { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.closedByClickAt = Date()
                    self?.close()
                }
            }
        ) {
            watchers.append(watcher)
        }
    }

    static func origin(under anchor: NSRect?, in visible: NSRect, size: CGSize) -> NSPoint {
        let edge: CGFloat = 8
        let middle = anchor?.midX ?? visible.maxX
        let left = min(
            max(middle - size.width / 2, visible.minX + edge),
            visible.maxX - size.width - edge
        )
        return NSPoint(
            x: left,
            y: min(anchor?.minY ?? visible.maxY, visible.maxY) - size.height - 6
        )
    }
}

/// A window that takes keys without making pomo the active app, so the app you were in stays the app you
/// are in.
final class ClockPanel: NSPanel {
    var onCancel: () -> Void = {}
    var onNudge: (Int) -> Void = { _ in }

    init(size: CGSize) {
        super.init(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        animationBehavior = .none
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        appearance = NSAppearance(named: .darkAqua)
        setAccessibilityLabel("pomo")
    }

    override var canBecomeKey: Bool {
        true
    }

    override func cancelOperation(_: Any?) {
        onCancel()
    }

    override func resignKey() {
        super.resignKey()
        // Another app took the keyboard, for example through the app switcher.
        DispatchQueue.main.async { [weak self] in
            guard let self, isVisible, !isKeyWindow, attachedSheet == nil else { return }
            onCancel()
        }
    }

    override func keyDown(with event: NSEvent) {
        switch event.specialKey {
        case .leftArrow, .downArrow: onNudge(-1)
        case .rightArrow, .upArrow: onNudge(1)
        default: super.keyDown(with: event)
        }
    }
}
