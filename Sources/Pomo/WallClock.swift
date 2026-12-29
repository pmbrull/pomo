import Foundation

/// The time. In debug builds `POMO_SPEED=60` makes a minute pass in a second, so a whole round and its
/// break can be watched from start to end.
struct WallClock {
    var now: () -> Date = { Date() }
    var speed = 1.0

    func wait(until date: Date) -> TimeInterval {
        max(0.01, date.timeIntervalSince(now()) / speed)
    }

    static func standard() -> WallClock {
        #if DEBUG
            if let speed = ProcessInfo.processInfo.environment["POMO_SPEED"].flatMap(Double.init),
               speed > 0
            {
                let start = Date()
                return WallClock(
                    now: { start.addingTimeInterval(Date().timeIntervalSince(start) * speed) },
                    speed: speed
                )
            }
        #endif
        return WallClock()
    }
}
