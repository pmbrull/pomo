import AppKit
import SwiftUI

/// A window over everything, full-screen apps included, that never takes the keyboard.
final class OverlayPanel: NSPanel {
    init(_ content: some View, level: NSWindow.Level) {
        super.init(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        contentView = NSHostingView(rootView: content)
        isOpaque = false
        backgroundColor = .clear
        self.level = level
        collectionBehavior = [.fullScreenAuxiliary, .ignoresCycle]
        // macOS would let it zoom in and out.
        animationBehavior = .none
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
    }
}
