import Foundation

/// Writes a time the way the Mac is set to, 12 or 24 hours, without am or pm: the hands say which.
public struct ClockText: Sendable {
    private let style: Date.FormatStyle

    public init(locale: Locale = .current, timeZone: TimeZone = .current) {
        style = Date.FormatStyle(locale: locale, timeZone: timeZone)
            .hour(.twoDigits(amPM: .omitted))
            .minute(.twoDigits)
    }

    public func string(_ date: Date) -> String {
        date.formatted(style)
    }
}

/// Every word on the panel.
public struct PanelText: Equatable, Sendable {
    public let title: String
    public let rounds: String
    public let big: String
    public let small: String
    public let apps: String
}

public extension FocusEngine {
    func panelText(_ setup: Setup, now: Date, clock: ClockText) -> PanelText {
        let left = "\(minutesLeft(at: now) ?? setup.focusMinutes) min left"
        let next = isLastRound(of: setup) ? setup.longBreakMinutes : setup.breakMinutes
        let title, big, small, apps: String
        switch stage {
        case .ready:
            title = setup.title
            big = "\(setup.focusMinutes) min"
            small = "then \(next) min break"
            apps = setup.apps.isEmpty ? setup.invitation : setup.chosenApps
        case .focusing:
            title = setup.title
            big = left
            small = "then \(next) min break"
            apps = setup.chosenApps + (setup.mode == .only && !setup.apps.isEmpty ? " open" : "")
        case .paused:
            title = setup.title
            big = left
            small = "paused"
            apps = setup.openApps
        case let .resting(span, isLong):
            title = isLong ? "long break" : "break"
            big = left
            small = "\(setup.title) again at \(clock.string(span.end))"
            apps = setup.openApps
        }
        return PanelText(
            title: title, rounds: "\(roundShown(of: setup))/\(setup.rounds)",
            big: big, small: small, apps: apps
        )
    }

    /// The menu bar clock for somebody who hears it instead of seeing it.
    func spoken(at now: Date) -> String {
        guard let left = minutesLeft(at: now) else { return "ready" }
        let time = left == 1 ? "1 minute left" : "\(left) minutes left"
        return switch stage {
        case .ready, .focusing: time
        case .paused: "paused, \(time)"
        case .resting: "break, \(time)"
        }
    }
}

private extension Setup {
    /// The first thing somebody new reads about the apps, so it says what choosing them does.
    var invitation: String {
        switch mode {
        case .only: "choose the apps that stay open"
        case .except: "choose the apps to hide"
        }
    }

    var chosenApps: String {
        guard let first = apps.first else { return "no apps chosen" }
        let words = ["two", "three", "four", "five", "six", "seven", "eight", "nine"]
        let these = switch apps.count {
        case 1: first.name.lowercased()
        case 2 ... 9: "these \(words[apps.count - 2])"
        default: "these \(apps.count)"
        }
        return (mode == .only ? "only " : "all but ") + these
    }

    var openApps: String {
        apps.isEmpty ? chosenApps : "every app open"
    }
}

/// The two lines on the card.
public struct CardText: Equatable, Sendable {
    public let title: String
    public let body: String

    /// The longest name that fits. The card grows with it up to here.
    private static let longestName = 22

    public static func bounce(app: String, opens: Date, clock: ClockText) -> CardText {
        var name = app.lowercased()
        if name.count > longestName {
            name = name.prefix(longestName - 1).trimmingCharacters(in: .whitespaces) + "…"
        }
        return CardText(title: "not yet", body: "\(name) opens at \(clock.string(opens))")
    }

    public static func happening(
        _ happening: Happening, setup: Setup, clock: ClockText
    ) -> CardText {
        switch happening {
        case let .focusStarted(span):
            CardText(title: setup.title, body: "until \(clock.string(span.end))")
        case let .breakStarted(span, isLong):
            CardText(
                title: isLong ? "long break" : "break",
                body: "\(Int(span.seconds / 60)) min" +
                    (setup.apps.isEmpty ? "" : ", every app open")
            )
        case .breakEnded:
            CardText(title: "break’s over", body: "start when you’re ready")
        }
    }
}

public extension Setup {
    /// What the ticks in settings mean.
    var ruleText: String {
        switch mode {
        case _ where apps.isEmpty: "nothing ticked, so nothing is hidden"
        case .only: "every other app is hidden while you focus"
        case .except: "ticked apps are hidden while you focus, the rest stay"
        }
    }
}
