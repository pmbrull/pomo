import AppKit
import PomoKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = PreferencesStore()
    private lazy var opensByItself = store.isFirstLaunch
    private lazy var coordinator = Coordinator(store: store, wallClock: .standard())
    private let doorman = Doorman()
    private let card = CardController()
    private let curtain = CurtainController()
    private lazy var statusItem = StatusItem { [weak self] in self?.togglePanel() }
    private lazy var panel = PanelController { [weak self] in
        guard let self else { return NSView() }
        return NSHostingView(rootView: PanelView(coordinator: coordinator, actions: actions))
    }

    private lazy var settings = SettingsController { [weak self] in
        guard let self else { return NSView() }
        return NSHostingView(rootView: SettingsView(coordinator: coordinator))
    }

    private var actions: PanelActions {
        PanelActions(
            start: { [weak self] in self?.begin { $0.start() } },
            pause: { [weak self] in self?.coordinator.pause() },
            resume: { [weak self] in self?.begin { $0.resume() } },
            endEarly: { [weak self] in self?.coordinator.endEarly() },
            skipBreak: { [weak self] in self?.begin { $0.skipBreak() } },
            stopBreak: { [weak self] in self?.coordinator.stopBreak() },
            setFocusMinutes: { [weak self] minutes in
                self?.coordinator.change { $0.current.focusMinutes = minutes }
            },
            selectSetup: { [weak self] id in self?.coordinator.change { $0.select(id) } },
            openSettings: { [weak self] in self?.openSettings() },
            quit: { NSApp.terminate(nil) }
        )
    }

    func applicationDidFinishLaunching(_: Notification) {
        Mono.register()
        NSApp.mainMenu = MainMenu.make(settings: #selector(openSettings), target: self)
        let isFirstLaunch = opensByItself
        coordinator.onChange = { [weak self] in self?.showState() }
        coordinator.onHappening = { [weak self] in self?.announce($0) }
        doorman.onBounce = { [weak self] in self?.explain($0) }
        doorman.onCover = { [weak self] in self?.cover($0, at: $1) }
        doorman.onUncover = { [weak self] in self?.curtain.uncover($0) }
        panel.onOpenOrClose = { [weak self] in self?.statusItem.setHighlighted($0) }
        panel.onNudge = { [weak self] in self?.nudge($0) }
        watchTheClock()
        coordinator.tick()
        // A menu bar app that opens to nothing looks broken the first time.
        if isFirstLaunch {
            DispatchQueue.main.async { self.panel.open(below: self.statusItem.button) }
        }
    }

    /// Opening pomo again, from Finder or Spotlight, is the way in when the menu bar is too full to show
    /// the clock.
    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        panel.open(below: statusItem.button)
        return false
    }

    private func togglePanel() {
        coordinator.tick()
        panel.toggle(below: statusItem.button)
    }

    /// A round begins: get out of the way of the app to study in.
    private func begin(_ action: (Coordinator) -> Void) {
        panel.close()
        action(coordinator)
    }

    private func nudge(_ steps: Int) {
        guard coordinator.engine.stage == .ready else { return }
        coordinator.change { $0.current.focusMinutes += steps * Limits.focusStep }
    }

    private func showState() {
        let (engine, setup) = (coordinator.engine, coordinator.setup)
        statusItem.show(engine, setup: setup, now: coordinator.wallClock.now())
        doorman.follow(engine.isBlocking ? setup : nil)
    }

    // MARK: - Cards

    private func announce(_ happening: Happening) {
        if coordinator.preferences.chimes {
            Chime.ring()
        }
        show(.happening(happening, setup: coordinator.setup, clock: ClockText()), icon: nil)
    }

    private func explain(_ app: NSRunningApplication) {
        guard let words = notYet(app) else { return }
        show(words, icon: app.bundleIdentifier.map(AppIcons.image) ?? app.icon)
    }

    private func cover(_ app: NSRunningApplication, at places: [NSRect]) {
        guard let words = notYet(app) else { return }
        curtain.cover(app, at: places, with: CurtainView(words: words) { [coordinator] in
            coordinator.face
        })
    }

    private func notYet(_ app: NSRunningApplication) -> CardText? {
        guard case let .focusing(span) = coordinator.engine.stage else { return nil }
        return .bounce(app: app.localizedName ?? "this app", opens: span.end, clock: ClockText())
    }

    private func show(_ text: CardText, icon: NSImage?) {
        let face = coordinator.face
        let isRunning = coordinator.engine.stage != .ready
        card.show(CardView(
            text: text, icon: icon,
            clock: MiniClock(face: face, dial: Dial(), isRunning: isRunning), tone: face.tone
        ))
    }

    @objc private func openSettings() {
        panel.close()
        settings.open()
    }

    /// Timers stand still while the Mac sleeps, and know nothing of the clock being set.
    private func watchTheClock() {
        let catchUp: @Sendable (Notification) -> Void = { [weak self] _ in
            MainActor.assumeIsolated { self?.coordinator.tick() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main, using: catchUp
        )
        for name in [NSNotification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            NotificationCenter.default.addObserver(
                forName: name,
                object: nil,
                queue: .main,
                using: catchUp
            )
        }
    }
}
