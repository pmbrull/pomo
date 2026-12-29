import AppKit
import PomoKit

extension ScreenContents {
    /// What can be seen right now, in AppKit's coordinates. Reading the list needs no permission as long as
    /// nobody asks for window titles, and it is right when an app's own hidden flag is not.
    @MainActor
    static func now() -> ScreenContents {
        let list = CGWindowListCopyWindowInfo(
            .optionOnScreenOnly,
            kCGNullWindowID
        ) as? [[CFString: Any]]
        // The list counts from the top of the first display, AppKit from its bottom.
        let top = NSScreen.screens.first?.frame.maxY ?? 0
        let windows = (list ?? []).compactMap { entry -> WindowFacts? in
            guard let owner = entry[kCGWindowOwnerPID] as? pid_t,
                  let layer = entry[kCGWindowLayer] as? Int,
                  let bounds = entry[kCGWindowBounds] as? NSDictionary,
                  let box = CGRect(dictionaryRepresentation: bounds)
            else { return nil }
            return WindowFacts(
                owner: owner, layer: layer, alpha: entry[kCGWindowAlpha] as? Double ?? 1,
                frame: CGRect(x: box.minX, y: top - box.maxY, width: box.width, height: box.height)
            )
        }
        return ScreenContents(
            windows: windows, displays: NSScreen.screens.map(\.frame),
            iconLayer: Int(CGWindowLevelForKey(.desktopIconWindow))
        )
    }
}
