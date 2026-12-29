import AppKit
import PomoKit

/// The clock in the menu bar, with the minutes left beside it while something is running.
@MainActor
final class StatusItem: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let onPress: () -> Void

    init(onPress: @escaping () -> Void) {
        self.onPress = onPress
        super.init()
        guard let button = item.button else { return }
        button.target = self
        button.action = #selector(press)
        // On the way down, like every other menu bar item.
        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        button.imagePosition = .imageLeading
    }

    var button: NSStatusBarButton? {
        item.button
    }

    @objc private func press() {
        onPress()
    }

    func setHighlighted(_ isHighlighted: Bool) {
        // The button clears its own highlight when the mouse comes up, so ours has to come after.
        DispatchQueue.main.async { self.item.button?.highlight(isHighlighted) }
    }

    func show(_ engine: FocusEngine, setup: Setup, now: Date) {
        guard let button = item.button else { return }
        button.image = Self.image(engine, setup: setup, now: now)
        button.attributedTitle = Self.title(engine, now: now)
        button.setAccessibilityLabel("pomo, \(engine.spoken(at: now))")
    }

    static func title(_ engine: FocusEngine, now: Date) -> NSAttributedString {
        guard let left = engine.minutesLeft(at: now) else { return NSAttributedString() }
        let colour: NSColor = switch engine.stage {
        case .resting: MenuBarInk.restText
        case .paused: .secondaryLabelColor
        case .ready, .focusing: .labelColor
        }
        return NSAttributedString(string: " \(left)", attributes: [
            .font: NSFont.monospacedDigitSystemFont(
                ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .medium
            ),
            .foregroundColor: colour,
        ])
    }

    static func image(_ engine: FocusEngine, setup: Setup, now: Date) -> NSImage {
        let face = engine.face(setup, now: now)
        let clock = MiniClock(face: face, dial: Dial(), isRunning: engine.stage != .ready)
        let slice = face.tone == .focus ? MenuBarInk.focus : MenuBarInk.rest
        let opacity = face.isPlanned ? 0.45 : 1
        // Drawn on demand, so the colours follow the menu bar when it turns light or dark.
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { bounds in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            clock.draw(in: context, size: bounds.width, ink: MiniClock.Ink(
                ring: (face.tone == .focus ? MenuBarInk.clock : MenuBarInk.rest).cgColor,
                hands: MenuBarInk.clock.cgColor,
                slice: slice.withAlphaComponent(opacity).cgColor,
                isSmall: true
            ))
            return true
        }
        image.cacheMode = .never
        return image
    }
}
