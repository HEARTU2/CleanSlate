import Foundation

struct Cancellation {
    let cancel: () -> Void
    init(_ cancel: @escaping () -> Void) { self.cancel = cancel }
}

/// One-shot timers on a monotonic clock. Tests substitute a clock they can advance by hand.
@MainActor protocol Scheduling {
    var now: TimeInterval { get }
    func after(_ delay: TimeInterval, _ work: @escaping @MainActor () -> Void) -> Cancellation
}

struct MainScheduler: Scheduling {
    /// Seconds since boot: unaffected by clock or time-zone changes.
    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    func after(_ delay: TimeInterval, _ work: @escaping @MainActor () -> Void) -> Cancellation {
        // Unlike `asyncAfter`, whose leeway grows with the delay, this fires within milliseconds.
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
        timer.schedule(deadline: .now() + delay, leeway: .milliseconds(10))
        // The handler keeps the timer alive until it has fired or been cancelled.
        timer.setEventHandler {
            timer.cancel()
            MainActor.assumeIsolated(work)
        }
        timer.activate()
        return Cancellation(timer.cancel)
    }
}

/// Ends the process if the main thread stops responding.
///
/// Every effect CleanSlate has on the Mac belongs to its process, so exiting restores
/// everything even when no other code is able to run.
final class Watchdog {
    private let limit: TimeInterval
    private let timer = DispatchSource.makeTimerSource(queue: .global(qos: .userInitiated))

    init(limit: TimeInterval = 10, onExpiry: @escaping @Sendable () -> Void = { _exit(EXIT_FAILURE) }) {
        self.limit = limit
        timer.setEventHandler(handler: onExpiry)
        timer.schedule(deadline: .now() + limit)
        timer.activate()
    }

    deinit { timer.cancel() }

    func heartbeat() { timer.schedule(deadline: .now() + limit) }
    func stop() { timer.cancel() }
}
