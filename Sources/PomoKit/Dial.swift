import CoreGraphics
import Foundation

/// The clock face as numbers: where things are, not what they look like. Degrees start at twelve o'clock
/// and grow clockwise; a minute is six of them.
public struct Dial: Sendable {
    public static let size = CGSize(width: 300, height: 246)
    public static let centre = CGPoint(x: 150, y: 123)
    public static let radius: CGFloat = 86

    /// Two time labels need this much between them to stay readable.
    private static let labelGap = 30.0

    public let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func minuteDegrees(_ date: Date) -> Double {
        let parts = calendar.dateComponents([.minute, .second, .nanosecond], from: date)
        let seconds = Double(parts.second ?? 0) + Double(parts.nanosecond ?? 0) / 1e9
        return (Double(parts.minute ?? 0) + seconds / 60) * 6
    }

    public func hourDegrees(_ date: Date) -> Double {
        let hour = calendar.component(.hour, from: date) % 12
        return Double(hour) * 30 + minuteDegrees(date) / 12
    }

    public static func point(at degrees: Double, radius: CGFloat) -> CGPoint {
        point(at: degrees, across: radius, down: radius)
    }

    /// Times are wider than they are tall, so they sit on an ellipse that leaves room at the sides.
    public static func labelPoint(at degrees: Double) -> CGPoint {
        point(at: degrees, across: radius + 34, down: radius + 25)
    }

    private static func point(at degrees: Double, across: CGFloat, down: CGFloat) -> CGPoint {
        let radians = degrees * .pi / 180
        return CGPoint(x: centre.x + across * sin(radians), y: centre.y - down * cos(radians))
    }

    /// Where to write the two times: at their markers, or pushed apart when those nearly touch, which
    /// happens both for a very short slice and for a full hour.
    public static func labelDegrees(start: Double, end: Double) -> (start: Double, end: Double) {
        let wanted = min(max(end - start, labelGap), 360 - labelGap)
        let push = (wanted - (end - start)) / 2
        return (start - push, end + push)
    }

    /// The round length for an end marker dragged to `point`.
    public func minutes(draggedTo point: CGPoint, start: Date, current: Int) -> Int {
        let degrees = atan2(point.x - Self.centre.x, Self.centre.y - point.y) * 180 / .pi
        let minutes = (Double(degrees) - minuteDegrees(start)) / 6
        // The same spot is also an hour more or less. The nearest reading to the current length is the one
        // the hand means; without it, 60 dragged a little further would snap to 5.
        let turns = ((Double(current) - minutes) / 60).rounded()
        let step = Double(Limits.focusStep)
        return Limits.focus.nearest(Int(((minutes + turns * 60) / step).rounded() * step))
    }
}
