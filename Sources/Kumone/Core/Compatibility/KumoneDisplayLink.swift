#if os(macOS)
import AppKit
import QuartzCore

/// Timer-backed replacement for `NSView.displayLink(target:selector:)` /
/// `CADisplayLink`, both of which require macOS 14.
///
/// The lyrics and debug animation paths only need a main-thread callback with
/// frame timestamps. A 120 Hz timer is sufficient on macOS 12 and avoids the
/// less portable CVDisplayLink callback thread management.
public final class KumoneDisplayLink: NSObject {
    private weak var target: NSObject?
    private let selector: Selector
    private var timer: Timer?

    public private(set) var timestamp: CFTimeInterval = 0
    public private(set) var targetTimestamp: CFTimeInterval = 0

    public var duration: CFTimeInterval {
        let delta = targetTimestamp - timestamp
        return delta > 0 ? delta : 1.0 / 60
    }

    public init(target: NSObject, selector: Selector) {
        self.target = target
        self.selector = selector
        super.init()
    }

    public func add(to runLoop: RunLoop, forMode mode: RunLoop.Mode) {
        invalidate()
        let timer = Timer(
            timeInterval: 1.0 / 120.0,
            target: self,
            selector: #selector(timerFired),
            userInfo: nil,
            repeats: true
        )
        runLoop.add(timer, forMode: mode)
        self.timer = timer
    }

    public func invalidate() {
        timer?.invalidate()
        timer = nil
        timestamp = 0
        targetTimestamp = 0
    }

    @objc private func timerFired() {
        guard let target else {
            invalidate()
            return
        }

        let now = CACurrentMediaTime()
        if timestamp <= 0 {
            timestamp = now - 1.0 / 60.0
        }
        targetTimestamp = now
        _ = target.perform(selector, with: self)
        timestamp = now
    }
}
#endif
