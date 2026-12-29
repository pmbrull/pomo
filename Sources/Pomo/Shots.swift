#if DEBUG
    import AppKit
    import PomoKit
    import SwiftUI

    /// Draws every state to a PNG without opening a window: the way to look at a change, and where the
    /// pictures in the README come from.
    @MainActor
    enum Shots {
        static func draw(into folder: URL) {
            _ = NSApplication.shared
            Mono.register()
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (name, moment) in moments {
                let panel = PanelContent(
                    engine: moment.engine, preferences: moment.preferences, now: moment.now,
                    actions: PanelActions()
                )
                write(panel, as: "panel-\(name)", size: Metrics.panel, into: folder)
            }
            for (name, card) in cards {
                write(card, as: "card-\(name)", into: folder)
            }
            let busy = playing(from: time(12, 26), for: 7)
            let words = CardText.bounce(app: "Slack", opens: time(12, 51), clock: ClockText())
            let curtain = CurtainView(words: words) {
                busy.engine.face(busy.preferences.current, now: busy.now)
            }
            write(curtain, as: "curtain", size: CGSize(width: 860, height: 540), into: folder)
            for (name, page) in settingsPages {
                write(page, as: "settings-\(name)", size: Metrics.settings, into: folder)
            }
            write(MenuBarStrip(), as: "menubar", size: CGSize(width: 420, height: 72), into: folder)
        }

        // MARK: - The states

        struct Moment {
            var engine: FocusEngine
            var preferences: Preferences
            var now: Date
        }

        static func time(_ hour: Int, _ minute: Int) -> Date {
            Calendar.current
                .date(bySettingHour: hour, minute: minute, second: 12, of: Date()) ?? Date()
        }

        static var study: Preferences {
            var preferences = Preferences()
            preferences.current.apps = [
                AppRef(bundleID: "md.obsidian", name: "Obsidian"),
                AppRef(bundleID: "com.apple.iBooksX", name: "Books"),
            ]
            return preferences
        }

        static func playing(
            from start: Date, for minutes: Double, _ given: Preferences? = nil
        ) -> Moment {
            let preferences = given ?? study
            var engine = FocusEngine()
            engine.start(preferences.current, now: start)
            let now = start.addingTimeInterval(minutes * 60)
            _ = engine.advance(preferences.current, startsNextRound: false, now: now)
            return Moment(engine: engine, preferences: preferences, now: now)
        }

        static func edited(_ edit: (inout Setup) -> Void) -> Preferences {
            var preferences = study
            edit(&preferences.current)
            return preferences
        }

        static var moments: [(String, Moment)] {
            let ready = { Moment(engine: FocusEngine(), preferences: $0, now: time(12, 33)) }
            var paused = playing(from: time(12, 26), for: 7)
            paused.engine.pause(now: paused.now)
            var stoppable = playing(from: time(16, 45), for: 27)
            stoppable.preferences.startsNextRound = true
            return [
                ("ready", ready(study)),
                ("ready-60", ready(edited { $0.focusMinutes = 60 })),
                ("ready-5", ready(edited { $0.focusMinutes = 5 })),
                ("first-launch", ready(Preferences())),
                ("ready-many-apps", ready(edited { setup in
                    setup.mode = .except
                    setup.apps += ["com.apple.Safari", "com.apple.mail", "com.apple.Music"].map {
                        AppRef(bundleID: $0, name: $0)
                    }
                })),
                ("focusing", playing(from: time(12, 26), for: 7)),
                ("last-minute", playing(from: time(10, 27), for: 24.7)),
                ("paused", paused),
                ("break", playing(from: time(16, 45), for: 27)),
                ("break-stoppable", stoppable),
                ("long-break", playing(from: time(9, 50), for: 30, edited { $0.rounds = 1 })),
            ]
        }

        static var settingsPages: [(String, SettingsContent)] {
            var preferences = study
            preferences.add()
            var write = preferences.setups[1]
            (write.name, write.mode, write.apps) = (
                "write",
                .except,
                [AppRef(bundleID: "com.tinyspeck.slackmacgap", name: "Slack")]
            )
            preferences.update(write)
            let installed = [
                ("Calendar", "com.apple.iCal"), ("Google Chrome", "com.google.Chrome"), (
                    "kitty",
                    "net.kovidgoyal.kitty"
                ),
                ("Mail", "com.apple.mail"), ("Music", "com.apple.Music"), (
                    "Notes",
                    "com.apple.Notes"
                ),
                ("Photos", "com.apple.Photos"), ("Safari", "com.apple.Safari"), (
                    "Slack",
                    "com.tinyspeck.slackmacgap"
                ),
            ].map { AppRef(bundleID: $0.1, name: $0.0) }
            func page(_ page: SettingsPage, isRunning: Bool = false) -> SettingsContent {
                SettingsContent(
                    preferences: preferences, isRunning: isRunning, installed: installed,
                    page: .constant(page), change: { _ in }
                )
            }
            return [
                ("study", page(.setup(preferences.setups[0].id), isRunning: true)),
                ("write", page(.setup(preferences.setups[1].id))),
                ("general", page(.general)),
            ]
        }

        static var cards: [(String, CardView)] {
            let clock = ClockText()
            let busy = playing(from: time(12, 26), for: 7)
            let resting = playing(from: time(16, 45), for: 25.1)
            func card(_ text: CardText, _ moment: Moment, icon: String? = nil) -> CardView {
                let face = moment.engine.face(moment.preferences.current, now: moment.now)
                let isRunning = moment.engine.stage != .ready
                return CardView(
                    text: text, icon: icon.map(AppIcons.image),
                    clock: MiniClock(face: face, dial: Dial(), isRunning: isRunning),
                    tone: face.tone
                )
            }
            let rest = Happening.breakStarted(Span(start: resting.now, minutes: 5), isLong: false)
            return [
                ("bounce", card(
                    .bounce(app: "Slack", opens: time(12, 51), clock: clock), busy,
                    icon: "com.tinyspeck.slackmacgap"
                )),
                ("bounce-long-name", card(
                    .bounce(app: "Microsoft PowerPoint 2027", opens: time(12, 51), clock: clock), busy,
                    icon: "com.google.Chrome"
                )),
                ("break", card(.happening(rest, setup: study.current, clock: clock), resting)),
                ("over", card(
                    .happening(.breakEnded(resting.now), setup: study.current, clock: clock),
                    Moment(engine: FocusEngine(), preferences: study, now: time(17, 15))
                )),
            ]
        }

        /// The menu bar clock on a dark and on a light menu bar.
        private struct MenuBarStrip: View {
            var body: some View {
                VStack(spacing: 0) {
                    ForEach([NSAppearance.Name.darkAqua, .aqua], id: \.self) { name in
                        HStack(spacing: 22) {
                            ForEach(
                                Shots.moments
                                    .filter {
                                        ["ready", "focusing", "paused", "break"].contains($0.0)
                                    },
                                id: \.0
                            ) {
                                Item(moment: $0.1, appearance: name)
                            }
                        }
                        .frame(width: 420, height: 36)
                        .background(name == .darkAqua ? Color.black.opacity(0.7) : Color.white)
                    }
                }
            }
        }

        private struct Item: NSViewRepresentable {
            let moment: Moment
            let appearance: NSAppearance.Name

            func makeNSView(context _: Context) -> NSButton {
                let button = NSButton()
                button.isBordered = false
                button.imagePosition = .imageLeading
                button.appearance = NSAppearance(named: appearance)
                button.image = StatusItem.image(
                    moment.engine, setup: moment.preferences.current, now: moment.now
                )
                button.attributedTitle = StatusItem.title(moment.engine, now: moment.now)
                return button
            }

            func updateNSView(_: NSButton, context _: Context) {}
        }

        // MARK: - Drawing

        /// Without a size, the picture is as large as the view wants to be.
        static func write(
            _ view: some View, as name: String, size fixed: CGSize? = nil, into folder: URL
        ) {
            let host = NSHostingView(rootView: view)
            let size = fixed ?? host.fittingSize
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless,
                backing: .buffered, defer: false
            )
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = host
            host.layoutSubtreeIfNeeded()
            // Some controls only get their contents on the next turn of the run loop.
            RunLoop.main.run(until: Date().addingTimeInterval(0.15))
            guard let picture = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2),
                pixelsHigh: Int(size.height * 2),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ) else { return print("could not draw \(name)") }
            picture.size = size
            host.cacheDisplay(in: host.bounds, to: picture)
            do {
                let file = folder.appendingPathComponent(name + ".png")
                try picture.representation(using: .png, properties: [:])?.write(to: file)
                print(file.path)
            } catch {
                print("could not write \(name): \(error)")
            }
        }
    }
#endif
