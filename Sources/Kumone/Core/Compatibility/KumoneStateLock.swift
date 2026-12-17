import Foundation

/// Back-deployment of `os.OSAllocatedUnfairLock` (macOS 13+) for macOS 12.
///
/// The call sites only need `init(initialState:)` and `withLock(_:)` with an
/// `inout` state, so an `NSLock`-guarded box is enough. Like the original it
/// is not recursive: never call `withLock` again from inside its own closure.
public final class KumoneStateLock<State>: @unchecked Sendable {
    private let lock = NSLock()
    private var state: State

    public init(initialState: State) {
        self.state = initialState
    }

    public func withLock<R>(_ body: (inout State) throws -> R) rethrows -> R {
        lock.lock()
        defer { lock.unlock() }
        return try body(&state)
    }
}