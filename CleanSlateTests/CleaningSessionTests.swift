import CoreGraphics
import Foundation
import Testing

@MainActor private final class FakeScheduler: Scheduling {
    private(set) var now: TimeInterval = 1000
    private var jobs: [(id: Int, due: TimeInterval, work: () -> Void)] = []
    private var nextID = 0
    var pendingCount: Int { jobs.count }

    func after(_ delay: TimeInterval, _ work: @escaping @MainActor () -> Void) -> Cancellation {
        nextID += 1
        let id = nextID
        jobs.append((id, now + delay, { MainActor.assumeIsolated(work) }))
        return Cancellation { [weak self] in self?.jobs.removeAll { $0.id == id } }
    }

    func advance(_ seconds: TimeInterval) {
        let end = now + seconds
        while let job = jobs.filter({ $0.due <= end + 1e-9 }).min(by: { ($0.due, $0.id) < ($1.due, $1.id) }) {
            jobs.removeAll { $0.id == job.id }
            now = max(now, job.due)
            job.work()
        }
        now = end
    }
}

@MainActor private final class FakeInput: InputBlocking {
    enum State { case idle, blocking, releasing, stopped }
    var state = State.idle
    var isHealthy = true
    var becomesReady = true
    var handler: ((InputEvent) -> Void)?

    func start(handler: @escaping (InputEvent) -> Void) {
        state = .blocking
        self.handler = handler
        if becomesReady { handler(.ready) }
    }
    func releaseAfterExitKey() { state = .releasing }
    func stop() { state = .stopped }
}

@MainActor private final class FakeScreens: ScreenCovering {
    var isCovered = false
    func cover() { isCovered = true }
    func uncover() { isCovered = false }
}

@MainActor private final class FakeEnvironment: EnvironmentGuarding {
    var isActive = false
    var problem: EndReason?
    var heartbeats = 0
    private var onInterruption: (@MainActor () -> Void)?
    func begin(onInterruption: @escaping @MainActor () -> Void) { isActive = true; self.onInterruption = onInterruption }
    func heartbeat() { heartbeats += 1 }
    func end() { isActive = false }
    func interrupt() { onInterruption?() }
}

@MainActor private struct Rig {
    let scheduler = FakeScheduler()
    let input = FakeInput()
    let screens = FakeScreens()
    let environment = FakeEnvironment()
    let session: CleaningSession

    init(timeout: TimeInterval? = 600) {
        session = CleaningSession(
            timeout: timeout, input: input, screens: screens, environment: environment, scheduler: scheduler)
    }

    func holdExitShortcut(_ modifiers: CGEventFlags = .maskCommand) {
        input.handler?(.exitKey(.key(isDown: true, isRepeat: false, modifiers: modifiers)))
    }

    /// Everything the user could be locked out by is gone.
    func expectRestored(_ reason: EndReason, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(session.phase == .terminated(reason), sourceLocation: sourceLocation)
        #expect(input.state == .stopped, sourceLocation: sourceLocation)
        #expect(!screens.isCovered, sourceLocation: sourceLocation)
        #expect(!environment.isActive, sourceLocation: sourceLocation)
        #expect(scheduler.pendingCount == 0, "no timer may outlive the session", sourceLocation: sourceLocation)
    }
}

@MainActor @Suite struct CleaningSessionTests {
    @Test func screensStayVisibleUntilInputBlockingIsVerified() {
        let rig = Rig()
        rig.input.becomesReady = false
        rig.session.start()
        #expect(rig.session.phase == .starting)
        #expect(!rig.screens.isCovered)
        rig.input.handler?(.ready)
        #expect(rig.session.phase == .cleaning)
        #expect(rig.screens.isCovered)
    }

    @Test func givesUpWhenInputBlockingCannotBeVerified() {
        let rig = Rig()
        rig.input.becomesReady = false
        rig.session.start()
        rig.scheduler.advance(3)
        rig.expectRestored(.inputFailed)
    }

    @Test func holdingTheShortcutEndsTheSessionAndWaitsForRelease() {
        let rig = Rig()
        var finished: EndReason?
        rig.session.onFinish = { finished = $0 }
        rig.session.start()
        rig.holdExitShortcut()
        rig.scheduler.advance(2.9)
        #expect(rig.screens.isCovered)
        rig.scheduler.advance(0.1)

        // Screens return at once; W stays blocked so it cannot close another app's window.
        #expect(!rig.screens.isCovered)
        #expect(rig.input.state == .releasing)
        #expect(rig.session.phase == .recovering(.shortcut))
        #expect(finished == nil)

        rig.input.handler?(.exitKeyReleased)
        #expect(finished == .shortcut)
        rig.expectRestored(.shortcut)
    }

    @Test func releasingWJustAfterTheDeadlineDoesNotWaitForAnotherRelease() {
        let rig = Rig()
        rig.session.start()
        rig.holdExitShortcut()
        rig.scheduler.advance(3)
        // Queued by the event tap an instant before the timer fired.
        rig.input.handler?(.exitKey(.key(isDown: false, isRepeat: false, modifiers: .maskCommand)))
        rig.expectRestored(.shortcut)
    }

    @Test func aLostKeyReleaseCannotKeepTheAppAlive() {
        let rig = Rig()
        rig.session.start()
        rig.holdExitShortcut()
        rig.scheduler.advance(3)
        rig.scheduler.advance(30)
        rig.expectRestored(.shortcut)
    }

    @Test func aBriefPressDoesNotExit() {
        let rig = Rig()
        rig.session.start()
        rig.holdExitShortcut()
        rig.scheduler.advance(0.2)
        rig.input.handler?(.exitKey(.key(isDown: false, isRepeat: false, modifiers: .maskCommand)))
        rig.scheduler.advance(10)
        #expect(rig.session.phase == .cleaning)
        #expect(rig.input.state == .blocking)
    }

    @Test func safetyTimeoutRestoresEverything() {
        let rig = Rig(timeout: 600)
        rig.session.start()
        rig.scheduler.advance(599)
        #expect(rig.session.phase == .cleaning)
        rig.scheduler.advance(1)
        rig.expectRestored(.timeout)
    }

    @Test func aTimeoutDuringTheHoldStillKeepsWFromReachingOtherApps() {
        let rig = Rig(timeout: 60)
        rig.session.start()
        rig.scheduler.advance(59)
        rig.holdExitShortcut()
        rig.scheduler.advance(1)
        #expect(!rig.screens.isCovered)
        #expect(rig.input.state == .releasing)
        rig.input.handler?(.exitKeyReleased)
        rig.expectRestored(.timeout)
    }

    @Test func withoutATimeLimitOnlyThePersonEndsTheSession() {
        let rig = Rig(timeout: nil)
        rig.session.start()
        rig.scheduler.advance(24 * 60 * 60)
        #expect(rig.session.phase == .cleaning)
        rig.holdExitShortcut()
        rig.scheduler.advance(3)
        rig.input.handler?(.exitKeyReleased)
        rig.expectRestored(.shortcut)
    }

    @Test func holdingShiftTooEndsTheSessionForSettings() {
        let rig = Rig()
        rig.session.start()
        rig.holdExitShortcut([.maskCommand, .maskShift])
        rig.scheduler.advance(3)
        // Letting W through now would close the settings window.
        #expect(rig.input.state == .releasing)
        rig.input.handler?(.exitKeyReleased)
        rig.expectRestored(.settings)
    }

    @Test func emergencyShortcutRestoresImmediately() {
        let rig = Rig()
        rig.session.start()
        rig.input.handler?(.emergency)
        rig.expectRestored(.emergency)
    }

    @Test func tapFailureRestoresImmediately() {
        let rig = Rig()
        rig.session.start()
        rig.input.handler?(.failed)
        rig.expectRestored(.inputFailed)
    }

    @Test func healthCheckCatchesASilentlyDeadTap() {
        let rig = Rig()
        rig.session.start()
        rig.input.isHealthy = false
        rig.scheduler.advance(1)
        #expect(rig.session.phase == .cleaning, "macOS may be about to report it, so the tap can be resumed")
        rig.scheduler.advance(1)
        rig.expectRestored(.inputFailed)
    }

    @Test func aTapThatRecoversDoesNotEndTheSession() {
        let rig = Rig()
        rig.session.start()
        for _ in 0..<3 {
            rig.input.isHealthy = false
            rig.scheduler.advance(1)
            rig.input.isHealthy = true
            rig.scheduler.advance(1)
        }
        #expect(rig.session.phase == .cleaning)
    }

    @Test(arguments: [EndReason.interrupted, .secureInput, .permissionLost])
    func anUnsafeEnvironmentEndsTheSessionWithinASecond(problem: EndReason) {
        let rig = Rig()
        rig.session.start()
        rig.environment.problem = problem
        rig.scheduler.advance(1)
        rig.expectRestored(problem)
    }

    @Test func heartbeatKeepsRunningWhileCleaning() {
        let rig = Rig()
        rig.session.start()
        rig.scheduler.advance(20)
        #expect(rig.environment.heartbeats == 20)
    }

    @Test func sleepOrSessionChangeRestoresEverything() {
        let rig = Rig()
        rig.session.start()
        rig.environment.interrupt()
        rig.expectRestored(.interrupted)
    }

    @Test func quittingRestoresEverythingWithoutWaitingForKeys() {
        let rig = Rig()
        rig.session.start()
        rig.holdExitShortcut()
        rig.scheduler.advance(3)
        rig.session.end(.quit)
        #expect(rig.input.state == .stopped)
        #expect(!rig.environment.isActive)
        #expect(rig.scheduler.pendingCount == 0)
    }

    @Test func finishesExactlyOnce() {
        let rig = Rig()
        var count = 0
        rig.session.onFinish = { _ in count += 1 }
        rig.session.start()
        rig.input.handler?(.emergency)
        rig.input.handler?(.failed)
        rig.environment.interrupt()
        rig.session.end(.quit)
        #expect(count == 1)
        rig.expectRestored(.emergency)
    }

    @Test func aTapRestartForgetsHeldKeys() {
        let rig = Rig()
        rig.session.start()
        rig.holdExitShortcut()
        rig.scheduler.advance(1)
        rig.input.handler?(.restarted)
        #expect(rig.session.phase == .cleaning)
        rig.scheduler.advance(5)
        #expect(rig.session.phase == .cleaning)
    }
}

@MainActor @Suite struct MainSchedulerTests {
    @Test func firesOnTimeAndCanBeCancelled() async throws {
        let scheduler = MainScheduler()
        let start = scheduler.now
        var fired: TimeInterval?
        var cancelledFired = false
        // Held on purpose: a timer must not need its cancellation to be kept alive.
        _ = scheduler.after(0.2) { fired = scheduler.now }
        scheduler.after(0.1) { cancelledFired = true }.cancel()
        try await Task.sleep(nanoseconds: 500_000_000)
        #expect(try #require(fired) - start >= 0.2)
        #expect(!cancelledFired)
    }
}

@Suite struct WatchdogTests {
    private final class Flag: @unchecked Sendable {
        private let lock = NSLock()
        private var value = false
        func raise() { lock.withLock { value = true } }
        var isRaised: Bool { lock.withLock { value } }
    }

    @Test func firesWhenHeartbeatsStop() async throws {
        let fired = Flag()
        let watchdog = Watchdog(limit: 0.05) { fired.raise() }
        watchdog.heartbeat()
        try await Task.sleep(nanoseconds: 500_000_000)
        #expect(fired.isRaised)
        watchdog.stop()
    }

    @Test func neverFiresOnceStopped() async throws {
        let fired = Flag()
        let watchdog = Watchdog(limit: 0.05) { fired.raise() }
        watchdog.heartbeat()
        watchdog.stop()
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(!fired.isRaised)
    }
}
