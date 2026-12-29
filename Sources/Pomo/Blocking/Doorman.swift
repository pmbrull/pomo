import AppKit
import PomoKit

/// Keeps blocked apps out of sight while a round runs. It only ever hides them (ADR-0001).
///
/// Which apps, where to go back to and what to try next are decided in `Setup.blocks`, `Home` and `Chase`.
/// This watches macOS and carries that out.
@MainActor
final class Doorman {
    /// A blocked app came forward and is being sent back.
    var onBounce: (NSRunningApplication) -> Void = { _ in }
    /// It is in full screen, which cannot be hidden, and has to be covered at these places.
    var onCover: (NSRunningApplication, [NSRect]) -> Void = { _, _ in }
    var onUncover: (NSRunningApplication) -> Void = { _ in }
    /// It is over: the app stayed away, or pomo stopped trying.
    var onOutcome: (NSRunningApplication) -> Void = { _ in }
    /// Whether somebody is picking apps at this moment.
    var isChoosing: () -> Bool = { false }

    /// Clearing the screen at the start brings other apps forward for a moment. Nobody opened those, so
    /// they get no card.
    private static let quietStart: TimeInterval = 1.5

    /// `nil` while nothing is blocked.
    private var setup: Setup?
    /// The apps used last, newest first.
    private var recent: [NSRunningApplication] = []
    private var chases: [pid_t: Chase] = [:]
    private var covered: Set<NSRunningApplication> = []
    /// What pomo hid itself. An app that somebody else hid is not pomo's to show again.
    private var putAway: Set<NSRunningApplication> = []
    private var hasToClearScreen = false
    /// Only the look planned last counts: an app that comes forward again starts over.
    private var turns: [pid_t: Int] = [:]
    private var quietUntil = Date.distantPast

    init() {
        if let front = NSWorkspace.shared.frontmostApplication {
            remember(front)
        }
        watch(NSWorkspace.didActivateApplicationNotification) { $0.cameForward($1) }
        watch(NSWorkspace.didLaunchApplicationNotification) { $0.showedUp($1) }
        watch(NSWorkspace.didUnhideApplicationNotification) { $0.showedUp($1) }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.spaceChanged() }
        }
    }

    /// Blocks what `setup` says from now on, or nothing.
    func follow(_ setup: Setup?) {
        // Renaming a setup or changing its lengths in the middle of a round blocks nothing new.
        let isSameRule = setup?.mode == self.setup?.mode && setup?.apps == self.setup?.apps
        let isEdit = setup != nil && self.setup != nil
        self.setup = setup
        guard !isSameRule else { return }
        chases = [:]
        covered.forEach(uncover)
        hasToClearScreen = setup != nil
        if isEdit {
            giveBack()
        }
        // Ticking the first app of a list blocks all the others. That can wait until the list is finished.
        if !isEdit || !isChoosing() {
            clearScreen()
        }
    }

    /// Hides what is blocked and in sight, unless that was done already.
    func clearScreen() {
        guard hasToClearScreen else { return }
        hasToClearScreen = false
        quietUntil = Date().addingTimeInterval(Self.quietStart)
        let screen = ScreenContents.now()
        sendAway { !$0.isHidden || screen.showing($0.processIdentifier) != .nothing }
    }

    /// Shows what pomo hid and does not block any more. The windows come back where they were and the
    /// keyboard
    /// stays where it is.
    func giveBack() {
        for app in putAway where setup?.blocks(AppFacts(app)) != true {
            putAway.remove(app)
            app.unhide()
        }
    }

    // MARK: - What macOS reports

    private func watch(
        _ name: Notification.Name,
        _ react: @escaping @MainActor (Doorman, NSRunningApplication) -> Void
    ) {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: name, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated {
                if let self, let app {
                    react(self, app)
                }
            }
        }
    }

    private func cameForward(_ app: NSRunningApplication) {
        remember(app)
        guard let setup, setup.blocks(AppFacts(app)) else { return }
        chase(app, isInFront: true)
        if Date() >= quietUntil {
            onBounce(app)
        }
    }

    private func showedUp(_ app: NSRunningApplication) {
        guard let setup, setup.blocks(AppFacts(app)) else {
            // Somebody brought it back. If they hide it again, it is theirs.
            putAway.remove(app)
            return
        }
        if chases[app.processIdentifier] == nil {
            chase(app)
        }
    }

    /// Swiping can bring a blocked app into view without bringing it forward, and leave a covered one
    /// behind, whose cover would then be in front of something else.
    private func spaceChanged() {
        covered.forEach { look(at: $0) }
        let screen = ScreenContents.now()
        sendAway { screen.showing($0.processIdentifier) != .nothing }
    }

    private func remember(_ app: NSRunningApplication) {
        let facts = AppFacts(app)
        guard facts.isRegular, !facts.isPomo else { return }
        recent.removeAll { $0 == app || $0.isTerminated }
        recent.insert(app, at: 0)
        recent = Array(recent.prefix(20))
    }

    // MARK: - Sending an app away

    private func sendAway(_ isInTheWay: (NSRunningApplication) -> Bool) {
        guard let setup else { return }
        let blocked = NSWorkspace.shared.runningApplications.filter { setup.blocks(AppFacts($0)) }
        for app in blocked where chases[app.processIdentifier] == nil && isInTheWay(app) {
            chase(app)
        }
    }

    /// `isInFront` is for the moment an app comes forward, when macOS still reports what was true before.
    private func chase(_ app: NSRunningApplication, isInFront: Bool? = nil) {
        chases[app.processIdentifier] = Chase()
        look(at: app, isInFront: isInFront)
    }

    private func look(at app: NSRunningApplication, isInFront: Bool? = nil) {
        let pid = app.processIdentifier
        guard setup != nil, var chase = chases[pid] else { return }
        guard !app.isTerminated else {
            chases[pid] = nil
            turns[pid] = nil
            return uncover(app)
        }
        let front = isInFront ?? (NSWorkspace.shared.frontmostApplication == app)
        let screen = ScreenContents.now()
        let fullScreen = screen.fullScreen(pid)
        let step = chase.next(Sighting(
            showing: screen.showing(pid), isHidden: app.isHidden,
            isInFront: front, isLaunching: !app.isFinishedLaunching
        ), now: Date())
        chases[pid] = chase
        if fullScreen.isEmpty {
            uncover(app)
        }

        switch step {
        case let .push(delay):
            if front {
                goHome()
            }
            // The answer is ignored on purpose: it is "no" even when the app does hide.
            app.hide()
            putAway.insert(app)
            look(at: app, in: delay)
        case let .unhide(delay):
            app.unhide()
            look(at: app, in: delay)
        case let .cover(delay):
            covered.insert(app)
            onCover(app, fullScreen)
            look(at: app, in: delay)
        case let .watch(delay):
            look(at: app, in: delay)
        case .done:
            chases[pid] = nil
            onOutcome(app)
        case .gaveUp:
            chases[pid] = nil
            NSLog(
                "pomo: %@ would not go away",
                app.bundleIdentifier ?? "an app without a bundle id"
            )
            onOutcome(app)
        }
    }

    private func uncover(_ app: NSRunningApplication) {
        if covered.remove(app) != nil {
            onUncover(app)
        }
    }

    private func look(at app: NSRunningApplication, in delay: TimeInterval) {
        let turn = turns[app.processIdentifier, default: 0] + 1
        turns[app.processIdentifier] = turn
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, turns[app.processIdentifier] == turn else { return }
            look(at: app)
        }
    }

    /// Brings the app that was used last forward, or Finder if there is none. A blocked one does not count.
    func goHome() {
        let open = NSWorkspace.shared.runningApplications
        recent.removeAll(where: \.isTerminated)
        let choice = Home.choose(
            recent: recent.map { AppFacts($0) }, running: open.map { AppFacts($0) }, setup: setup
        )
        let home = (recent + open).first { AppFacts($0) == choice }
            ?? NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder")
            .first
        home?.activate()
    }
}
