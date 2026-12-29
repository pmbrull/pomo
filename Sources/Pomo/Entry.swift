import AppKit

@main
@MainActor
enum Entry {
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        #if DEBUG
            if arguments.first == "shots", let folder = arguments.last {
                return Shots.draw(into: URL(fileURLWithPath: folder, isDirectory: true))
            }
        #endif
        if arguments.first == "doctor" {
            return Doctor.run(arguments)
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}
