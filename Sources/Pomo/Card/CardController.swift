import AppKit
import SwiftUI

/// Shows one card at a time, over whatever is on screen, without taking the keyboard or the mouse.
@MainActor
final class CardController {
    private static let showing: TimeInterval = 2.5
    private static let appearing: TimeInterval = 0.15
    private static let fading: TimeInterval = 0.3

    private var window: OverlayPanel?
    private var leaving: DispatchWorkItem?

    func show(_ card: CardView) {
        let isReplacing = window != nil
        window?.orderOut(nil)
        let window = OverlayPanel(card, level: .statusBar)
        window.hasShadow = true
        window.ignoresMouseEvents = true
        window.collectionBehavior.formUnion([.canJoinAllSpaces, .stationary])
        let size = window.contentView?.fittingSize ?? .zero
        window.setFrame(NSRect(origin: Self.origin(for: size), size: size), display: true)
        if isReplacing {
            window.orderFrontRegardless()
        } else {
            window.alphaValue = 0
            window.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Self.appearing
                window.animator().alphaValue = 1
            }
        }
        self.window = window
        NSAccessibility.post(
            element: NSApp as Any,
            notification: .announcementRequested,
            userInfo: [
                .announcement: "\(card.text.title), \(card.text.body)",
                .priority: NSAccessibilityPriorityLevel.high.rawValue,
            ]
        )

        leaving?.cancel()
        let leaving = DispatchWorkItem { [weak self] in self?.leave() }
        self.leaving = leaving
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.showing, execute: leaving)
    }

    private func leave() {
        guard let window else { return }
        self.window = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fading
            window.animator().alphaValue = 0
        } completionHandler: {
            window.orderOut(nil)
        }
    }

    /// High on the screen the mouse is on: that is where somebody just clicked.
    private static func origin(for size: CGSize) -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        let area = screen?.visibleFrame ?? .zero
        return NSPoint(
            x: area.midX - size.width / 2,
            y: area.maxY - area.height * 0.16 - size.height
        )
    }
}
