import Foundation

/// Second-based duration used on the macOS 12 compatibility path.
///
/// The system `Duration`/`Clock` APIs require macOS 13. The app only needs
/// simple deadlines, delays and millisecond reporting, so a `TimeInterval`
/// wrapper is enough and keeps call sites readable.
public struct KumoneDuration: Comparable, Sendable {
    public let seconds: TimeInterval

    public init(seconds: TimeInterval) {
        self.seconds = max(0, seconds)
    }

    public static func seconds(_ value: TimeInterval) -> KumoneDuration {
        KumoneDuration(seconds: value)
    }

    public static func milliseconds(_ value: TimeInterval) -> KumoneDuration {
        KumoneDuration(seconds: max(0, value) / 1000)
    }

    public var milliseconds: TimeInterval {
        seconds * 1000
    }

    public static func < (lhs: KumoneDuration, rhs: KumoneDuration) -> Bool {
        lhs.seconds < rhs.seconds
    }

    public static func == (lhs: KumoneDuration, rhs: KumoneDuration) -> Bool {
        lhs.seconds == rhs.seconds
    }
}

/// A small wall-clock instant. Sync cleanup deadlines are long-lived, so
/// `Date` is preferable to an uptime clock there; debug measurements only
/// need millisecond resolution.
public struct KumoneInstant: Comparable, Sendable {
    public let timeIntervalSinceReferenceDate: TimeInterval

    public static var now: KumoneInstant { KumoneClock.now }

    public init(timeIntervalSinceReferenceDate: TimeInterval) {
        self.timeIntervalSinceReferenceDate = timeIntervalSinceReferenceDate
    }

    public func duration(to other: KumoneInstant) -> KumoneDuration {
        KumoneDuration(seconds: other.timeIntervalSinceReferenceDate - timeIntervalSinceReferenceDate)
    }

    public func advanced(by duration: KumoneDuration) -> KumoneInstant {
        KumoneInstant(
            timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate + duration.seconds
        )
    }

    public static func - (lhs: KumoneInstant, rhs: KumoneInstant) -> KumoneDuration {
        rhs.duration(to: lhs)
    }

    public static func < (lhs: KumoneInstant, rhs: KumoneInstant) -> Bool {
        lhs.timeIntervalSinceReferenceDate < rhs.timeIntervalSinceReferenceDate
    }

    public static func == (lhs: KumoneInstant, rhs: KumoneInstant) -> Bool {
        lhs.timeIntervalSinceReferenceDate == rhs.timeIntervalSinceReferenceDate
    }
}

public enum KumoneClock {
    public static var now: KumoneInstant {
        KumoneInstant(timeIntervalSinceReferenceDate: Date().timeIntervalSinceReferenceDate)
    }
}

/// `Task.sleep(for:)` needs macOS 13; this is the back-deployed equivalent.
/// Kept as a free function so call sites inside `Task { ... }` do not have to
/// spell out `Task<Never, Never>`.
public func kumoneSleep(seconds: TimeInterval) async throws {
    let clamped = max(0, seconds)
    let nanoseconds = UInt64(min(clamped * 1_000_000_000, TimeInterval(UInt64.max)))
    try await Task<Never, Never>.sleep(nanoseconds: nanoseconds)
}

public func kumoneSleep(milliseconds: TimeInterval) async throws {
    try await kumoneSleep(seconds: max(0, milliseconds) / 1000)
}

public func kumoneSleep(_ duration: KumoneDuration) async throws {
    try await kumoneSleep(seconds: duration.seconds)
}
