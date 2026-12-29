import AppKit
import PomoKit

/// `pomo doctor`: what the current setup would do on this Mac, without starting anything.
/// `pomo doctor --bounce <bundle id>`: really blocks that one app for 30 seconds and says how it went.
@MainActor
enum Doctor {
    static func run(_ arguments: [String]) {
        if let flag = arguments.firstIndex(of: "--bounce") {
            guard arguments.indices.contains(flag + 1) else {
                return print(
                    "usage: pomo doctor --bounce <bundle id>, for example com.apple.calculator"
                )
            }
            bounce(arguments[flag + 1])
        } else {
            report()
        }
    }

    private static func report() {
        let preferences = PreferencesStore().load()
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "(not bundled)"
        print("pomo \(version) on macOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
        for setup in preferences.setups {
            let mark = setup.id == preferences.currentID ? "*" : " "
            let lengths = "\(setup.focusMinutes)/\(setup.breakMinutes)/\(setup.longBreakMinutes) min"
            print(
                "\(mark) \(setup.name): \(lengths), \(setup.rounds) rounds, \(setup.mode.rawValue)"
            )
            for app in setup.apps {
                let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleID)
                print("    \(app.name) (\(app.bundleID))\(url == nil ? ", not installed" : "")")
            }
        }
        print("\nrunning now, under \(preferences.current.name):")
        for app in NSWorkspace.shared.runningApplications where AppFacts(app).isRegular {
            let verdict = preferences.current.blocks(AppFacts(app)) ? "blocked" : "stays"
            print(
                "  \(verdict.padding(toLength: 9, withPad: " ", startingAt: 0))\(app.bundleIdentifier ?? "?")"
            )
        }
    }

    private static func bounce(_ bundleID: String) {
        // Printed as it happens even into a file, which is how this gets attached to a bug report.
        setvbuf(stdout, nil, _IOLBF, 0)
        Mono.register()
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        let end = Date().addingTimeInterval(30)
        let setup = Setup(
            name: "doctor",
            mode: .except,
            apps: [AppRef(bundleID: bundleID, name: bundleID)]
        )
        var engine = FocusEngine()
        engine.start(setup, now: Date())
        let doorman = Doorman()
        let curtain = CurtainController()
        var tries = 0

        doorman.onBounce = { app in
            tries += 1
            print("\(tries). \(app.localizedName ?? bundleID) came forward")
        }
        doorman.onCover = { app, places in
            if !curtain.isCovering(app) {
                print("   in full screen, covered")
            }
            let words = CardText.bounce(
                app: app.localizedName ?? bundleID,
                opens: end,
                clock: ClockText()
            )
            curtain.cover(app, at: places, with: CurtainView(words: words) { [engine] in
                engine.face(setup, now: Date())
            })
        }
        doorman.onUncover = { app in
            print("   out of that space, cover removed")
            curtain.uncover(app)
        }
        doorman.onOutcome = { app in
            let front = NSWorkspace.shared.frontmostApplication?.localizedName ?? "nothing"
            let isGone = ScreenContents.now().showing(app.processIdentifier) == .nothing
            print("   \(isGone ? "out of sight" : "STILL THERE"), in front: \(front)")
        }
        doorman.follow(setup)
        print("blocking \(bundleID) for 30 seconds. Try to open it.")
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            print("done, \(tries) tries")
            exit(0)
        }
        withExtendedLifetime(doorman) { app.run() }
    }
}
