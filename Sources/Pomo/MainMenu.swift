import AppKit

/// Never seen, because pomo has no menu bar of its own. But copy, paste, undo and close only work in a
/// window when there is a menu that has them.
@MainActor
enum MainMenu {
    static func make(settings: Selector, target: AnyObject) -> NSMenu {
        let open = NSMenuItem(title: "settings…", action: settings, keyEquivalent: ",")
        open.target = target
        let redo = NSMenuItem(title: "redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]

        let menu = NSMenu()
        for (title, items) in [
            ("pomo", [
                open,
                NSMenuItem(
                    title: "quit pomo",
                    action: #selector(NSApplication.terminate),
                    keyEquivalent: "q"
                ),
            ]),
            ("edit", [
                NSMenuItem(title: "undo", action: Selector(("undo:")), keyEquivalent: "z"),
                redo,
                NSMenuItem(title: "cut", action: #selector(NSText.cut), keyEquivalent: "x"),
                NSMenuItem(title: "copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
                NSMenuItem(title: "paste", action: #selector(NSText.paste), keyEquivalent: "v"),
                NSMenuItem(
                    title: "select all",
                    action: #selector(NSText.selectAll),
                    keyEquivalent: "a"
                ),
            ]),
            ("window", [
                NSMenuItem(
                    title: "close",
                    action: #selector(NSWindow.performClose),
                    keyEquivalent: "w"
                ),
            ]),
        ] {
            let submenu = NSMenu(title: title)
            submenu.items = items
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.addItem(item)
        }
        return menu
    }
}
