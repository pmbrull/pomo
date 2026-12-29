import AppKit
import CoreImage

/// App icons, trimmed to what can be seen. Some fill their square and some leave a wide margin, so side by
/// side at the same size they look like different sizes.
@MainActor
enum AppIcons {
    private static var trimmed: [String: NSImage] = [:]

    static func image(for bundleID: String) -> NSImage {
        if let known = trimmed[bundleID] {
            return known
        }
        let image = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
            .map { ownIcon(of: $0) ?? NSWorkspace.shared.icon(forFile: $0.path) }
            ?? NSWorkspace.shared.icon(for: .applicationBundle)
        let result = trim(image)
        trimmed[bundleID] = result
        return result
    }

    /// The icon of an app that has to wait: grey and a little darker. Part of the picture and not a view
    /// filter, because `pomo shots` cannot draw those.
    static func waiting(_ image: NSImage) -> NSImage {
        guard let colours = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        let grey = CIImage(cgImage: colours).applyingFilter("CIColorControls", parameters: [
            kCIInputSaturationKey: 0.1, kCIInputBrightnessKey: -0.18,
        ])
        // Without a working colour space the numbers above mean what they do in a stylesheet.
        let context = CIContext(options: [.workingColorSpace: NSNull()])
        guard let result = context.createCGImage(grey, from: grey.extent) else { return image }
        return NSImage(cgImage: result, size: image.size)
    }

    /// macOS puts icons drawn before the current style on a grey plate. Next to each other on a dark panel
    /// the plates are all one sees, so those apps are shown with the picture they shipped.
    private static func ownIcon(of app: URL) -> NSImage? {
        guard let bundle = Bundle(url: app),
              bundle.object(forInfoDictionaryKey: "CFBundleIconName") == nil,
              let name = bundle.object(forInfoDictionaryKey: "CFBundleIconFile") as? String
        else { return nil }
        return bundle.image(forResource: name)
    }

    private static func trim(_ image: NSImage) -> NSImage {
        let side = 128
        guard let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        NSGraphicsContext.restoreGraphicsState()

        guard let pixels = context.data?.bindMemory(to: UInt8.self, capacity: side * side * 4),
              let drawn = context.makeImage() else { return image }
        var rows = Set<Int>(), columns = Set<Int>()
        // Half opaque is the shape itself; anything fainter is the shadow around it.
        for row in 0 ..< side {
            for column in 0 ..< side where pixels[(row * side + column) * 4 + 3] > 127 {
                rows.insert(row)
                columns.insert(column)
            }
        }
        guard let top = rows.min(), let bottom = rows.max(),
              let left = columns.min(), let right = columns.max() else { return image }
        let edge = max(bottom - top, right - left) + 1
        let square = CGRect(
            x: (left + right + 1 - edge) / 2, y: (top + bottom + 1 - edge) / 2, width: edge,
            height: edge
        )
        guard let visible = drawn.cropping(to: square) else { return image }
        return NSImage(cgImage: visible, size: NSSize(width: 64, height: 64))
    }
}
