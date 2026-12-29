import AppKit

@MainActor
enum Chime {
    private static let sound: NSSound? = {
        let sound = NSSound(named: "Glass")
        sound?.volume = 0.5
        return sound
    }()

    static func ring() {
        // Still ringing from the last one: start over instead of staying silent.
        sound?.stop()
        sound?.play()
    }
}
