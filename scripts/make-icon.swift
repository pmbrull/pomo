// Draws the app icon, the clock at 10:00 with 25 minutes marked on it, at every size an icns wants, into
// the folder given as the first argument. `make-icon.sh` packs them. To change the icon, change this.
import AppKit

func colour(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha
    )
}

/// Everything is measured on Apple's grid of 1024 points, so each size is drawn and not scaled down.
func draw(pixels: Int) -> NSBitmapImageRep {
    guard let picture = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: picture) else {
        fatalError("could not make a \(pixels) pixel bitmap")
    }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

    let isTiny = pixels <= 64
    let centre = NSPoint(x: 512, y: 512)
    let radius: CGFloat = isTiny ? 330 : 312

    /// Clockwise from 12 o'clock.
    func point(_ degrees: CGFloat, _ distance: CGFloat) -> NSPoint {
        let angle = (90 - degrees) * .pi / 180
        return NSPoint(x: centre.x + cos(angle) * distance, y: centre.y + sin(angle) * distance)
    }
    func line(_ degrees: CGFloat, from: CGFloat, to: CGFloat, width: CGFloat, _ colour: NSColor) {
        let path = NSBezierPath()
        path.move(to: point(degrees, from))
        path.line(to: point(degrees, to))
        path.lineWidth = width
        path.lineCapStyle = .round
        colour.setStroke()
        path.stroke()
    }
    func circle(_ size: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: centre.x - size, y: centre.y - size, width: size * 2, height: size * 2))
    }

    let plate = NSBezierPath(
        roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185
    )
    NSGradient(starting: colour(0x1B3B4D), ending: colour(0x09131C))?.draw(in: plate, angle: -90)

    let face = circle(radius)
    NSGradient(starting: colour(0x18364A), ending: colour(0x0A1822))?
        .draw(in: face, relativeCenterPosition: .zero)
    face.lineWidth = isTiny ? 26 : 9
    colour(0xA0E2F0, isTiny ? 0.6 : 0.4).setStroke()
    face.stroke()

    let end: CGFloat = 150
    let slice = NSBezierPath()
    slice.move(to: centre)
    slice.appendArc(withCenter: centre, radius: radius - 8, startAngle: 90, endAngle: 90 - end, clockwise: true)
    slice.close()
    NSGraphicsContext.saveGraphicsState()
    slice.addClip()
    NSGradient(colors: [colour(0x26BCD4, 0.4), colour(0x26BCD4, 0.7), colour(0x4FDCEA, 0.95)])?
        .draw(fromCenter: centre, radius: 0, toCenter: centre, radius: radius, options: [])
    NSGraphicsContext.restoreGraphicsState()

    if !isTiny {
        for hour in 0 ..< 12 {
            line(CGFloat(hour) * 30, from: radius - 58, to: radius - 30, width: 12, colour(0xDDF6FB, 0.75))
        }
        let rim = NSBezierPath()
        rim.appendArc(withCenter: centre, radius: radius - 4, startAngle: 90, endAngle: 90 - end, clockwise: true)
        rim.lineWidth = 18
        colour(0x5FDFEC).setStroke()
        rim.stroke()
        line(0, from: radius - 62, to: radius + 18, width: 24, colour(0xFFB66E))
    }
    line(end, from: radius - (isTiny ? 90 : 62), to: radius + (isTiny ? 0 : 18), width: isTiny ? 62 : 24, colour(0xFFB66E))

    let white = colour(0xF0FDFF)
    line(300, from: 0, to: 158, width: isTiny ? 62 : 38, white)
    line(0, from: 0, to: isTiny ? 230 : 232, width: isTiny ? 52 : 26, white)
    white.setFill()
    circle(isTiny ? 36 : 33).fill()
    if !isTiny {
        colour(0x0C1B26).setFill()
        circle(13).fill()
    }
    return picture
}

guard CommandLine.arguments.count == 2 else { fatalError("usage: swift make-icon.swift <folder>") }
let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        guard let png = draw(pixels: points * scale).representation(using: .png, properties: [:]) else {
            fatalError("could not encode \(points) points at \(scale)x")
        }
        try png.write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
    }
}
