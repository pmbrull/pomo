import Foundation

/// One window, as macOS lists it.
public struct WindowFacts: Equatable, Sendable {
    public let owner: Int32
    public let layer: Int
    public let alpha: Double
    public let frame: CGRect

    public init(owner: Int32, layer: Int, alpha: Double = 1, frame: CGRect) {
        self.owner = owner
        self.layer = layer
        self.alpha = alpha
        self.frame = frame
    }

    /// Not a menu, a floating panel or the Dock, which live on other layers, and not one of the invisible
    /// or tiny windows many apps keep around for good.
    var isOrdinary: Bool {
        layer == 0 && alpha > 0 && frame.width > 40 && frame.height > 40
    }
}

/// Everything on screen at one moment. Frames of windows and displays only have to count from the same
/// corner.
public struct ScreenContents: Sendable {
    private let windows: [WindowFacts]
    private let displays: [CGRect]
    private let iconLayer: Int

    /// The menu bar is less than this, on every Mac so far.
    private static let menuBar: CGFloat = 45

    /// `iconLayer` is where Finder draws the icons of the desktop.
    public init(windows: [WindowFacts], displays: [CGRect], iconLayer: Int) {
        self.windows = windows
        self.displays = displays
        self.iconLayer = iconLayer
    }

    public func showing(_ owner: Int32) -> Sighting.Showing {
        guard windows.contains(where: { $0.owner == owner && $0.isOrdinary })
        else { return .nothing }
        return fullScreen(owner).isEmpty ? .window : .fullScreen
    }

    /// Where `owner` has windows in full screen.
    public func fullScreen(_ owner: Int32) -> [CGRect] {
        windows.filter { $0.owner == owner && $0.isOrdinary && isFullScreen($0) }.map(\.frame)
    }

    /// Size alone proves nothing: next to a notch, full screen stops at the menu bar, like any window made
    /// as large as it goes. But an ordinary desktop has Finder's icons on it, or windows of other apps.
    private func isFullScreen(_ window: WindowFacts) -> Bool {
        let middle = CGPoint(x: window.frame.midX, y: window.frame.midY)
        guard let display = displays.first(where: { $0.contains(middle) }),
              window.frame.height >= display.height - Self.menuBar
        else { return false }
        return !windows.contains { other in
            other.owner != window.owner && (other.isOrdinary || other.layer == iconLayer)
                && other.frame.intersects(window.frame.insetBy(dx: 4, dy: 4))
        }
    }
}
