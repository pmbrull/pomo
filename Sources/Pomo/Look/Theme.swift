import AppKit
import CoreText
import SwiftUI

/// The approved look, in one place. Every colour, font and size on screen comes from here.
enum Palette {
    static let panel = [Color(hex: 0x112230), Color(hex: 0x09131C)]
    static let panelEdge = Color(hex: 0x96E0EE, 0.22)
    static let card = [Color(hex: 0x132635), Color(hex: 0x0A151F)]
    static let cardEdge = Color(hex: 0x96E0EE, 0.28)
    static let cardTitle = Color(hex: 0xE6FBFF)
    static let cardText = Color(hex: 0x9FC9D4)

    static let face = [Color(hex: 0x16303F), Color(hex: 0x0A1822)]
    static let faceEdge = Color(hex: 0xA0E2F0, 0.26)
    static let marks = Color(hex: 0xBFE6EE)
    static let ends = Color(hex: 0xFFB66E)
    static let hands = Color(hex: 0xF0FDFF)
    static let hole = Color(hex: 0x0C1B26)

    static let text = Color(hex: 0xBFE6EE)
    static let bigText = Color(hex: 0xE6FBFF)
    static let smallText = Color(hex: 0x86B4C0)

    static let sidebar = Color(hex: 0x0A1720)
    static let line = Color(hex: 0x96E0EE, 0.12)
    static let selected = Color(hex: 0x96E0EE, 0.14)
    static let hovered = Color(hex: 0x96E0EE, 0.06)
    static let warning = Color(hex: 0xFFB66E)

    static let button = Color(hex: 0x96E0EE, 0.09)
    static let buttonHover = Color(hex: 0x96E0EE, 0.17)
    static let buttonEdge = Color(hex: 0xA0E2F0, 0.26)
    static let main = Color(hex: 0x35C4DA)
    static let mainHover = Color(hex: 0x5CD8EA)
    static let mainText = Color(hex: 0x04222B)
}

/// The colours of a slice of time: teal for focus, green for a break.
struct SliceColours {
    let slice: Gradient
    let rim: Color
    let gone: Color
    let mini: Color

    static let focus = SliceColours(
        slice: Gradient(stops: [
            .init(color: Color(hex: 0x26BCD4, 0.22), location: 0),
            .init(color: Color(hex: 0x26BCD4, 0.46), location: 0.55),
            .init(color: Color(hex: 0x4FDCEA, 0.74), location: 1),
        ]),
        rim: Color(hex: 0x5FDFEC), gone: Color(hex: 0x26BCD4, 0.13), mini: Color(hex: 0x35CFE2)
    )
    static let rest = SliceColours(
        slice: Gradient(stops: [
            .init(color: Color(hex: 0x63CFB4, 0.22), location: 0),
            .init(color: Color(hex: 0x63CFB4, 0.48), location: 0.55),
            .init(color: Color(hex: 0xA0ECD0, 0.78), location: 1),
        ]),
        rim: Color(hex: 0x8FE3C4), gone: Color(hex: 0x63CFB4, 0.13), mini: Color(hex: 0x7FDCBC)
    )
}

/// The menu bar is light or dark depending on the wallpaper, so its colours come in pairs.
enum MenuBarInk {
    static let clock = NSColor.pair(dark: 0xEEFAFD, light: 0x13222C)
    static let focus = NSColor.pair(dark: 0x35CFE2, light: 0x1AA9BF)
    static let rest = NSColor.pair(dark: 0x7FDCBC, light: 0x2FA883)
    static let restText = NSColor.pair(dark: 0x8FE3C4, light: 0x13795B)
}

enum Metrics {
    static let panel = CGSize(width: 300, height: 458)
    static let panelRadius: CGFloat = 18
    static let margin: CGFloat = 20
    static let buttonHeight: CGFloat = 35
    /// What the words on a card get at least, next to an icon and without one. A long name makes it wider.
    static let cardWords: CGFloat = 183
    static let cardWordsAlone: CGFloat = 230
    static let settings = CGSize(width: 680, height: 620)
    static let sidebar: CGFloat = 164
    static let cardRadius: CGFloat = 46
}

enum Mono: String, CaseIterable {
    case extraLight = "JetBrainsMono-ExtraLight"
    case light = "JetBrainsMono-Light"
    case regular = "JetBrainsMono-Regular"
    case medium = "JetBrainsMono-Medium"

    func callAsFunction(_ size: CGFloat) -> Font {
        .custom(rawValue, fixedSize: size)
    }

    /// The fonts ship inside the app. Without them it still runs, in whatever macOS picks instead, so a
    /// failure is written down where a bug report would find it.
    static func register() {
        let folder = Bundle.main.resourceURL?.appendingPathComponent("Fonts")
        for face in allCases {
            guard let file = folder?.appendingPathComponent(face.rawValue + ".ttf")
            else { continue }
            var problem: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(file as CFURL, .process, &problem) {
                NSLog(
                    "pomo: could not load %@: %@",
                    file.path,
                    "\(problem?.takeRetainedValue() as Any)"
                )
            }
        }
    }
}

extension Color {
    init(hex: UInt32, _ opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

private extension NSColor {
    static func pair(dark: UInt32, light: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light))
        }
    }
}
