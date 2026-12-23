import Foundation

enum InputEvent {
    /// The event tap is installed and has been seen to intercept and drop an event.
    case ready
    case exitKey(ExitKeyEvent)
    /// Force Quit (Command-Option-Escape) was pressed.
    case emergency
    /// The exit key was let go after the session ended.
    case exitKeyReleased
    /// macOS paused blocking and it was resumed, so key releases may have been missed.
    case restarted
    case failed
}

@MainActor protocol InputBlocking: AnyObject {
    var isHealthy: Bool { get }
    func start(handler: @escaping (InputEvent) -> Void)
    /// Restores all input except the exit key, which is probably still held down.
    func releaseAfterExitKey()
    func stop()
}

@MainActor protocol ScreenCovering: AnyObject {
    func cover()
    func uncover()
}

@MainActor protocol EnvironmentGuarding: AnyObject {
    /// Why cleaning must stop, or nil while it is safe to go on.
    var problem: EndReason? { get }
    func begin(onInterruption: @escaping @MainActor () -> Void)
    func heartbeat()
    func end()
}

/// Runs one cleaning session, from blocking input to giving it back.
///
/// Every way out goes through `end(_:)`, which undoes everything and works only once.
@MainActor final class CleaningSession {
    private(set) var phase = Phase.ready
    var onFinish: ((EndReason) -> Void)?

    private static let startLimit: TimeInterval = 3
    private static let healthInterval: TimeInterval = 1
    private static let releaseLimit: TimeInterval = 30

    /// Nil when only the person ends the session.
    private let timeout: TimeInterval?
    private let input: InputBlocking
    private let screens: ScreenCovering
    private let environment: EnvironmentGuarding
    private let scheduler: Scheduling

    private var shortcut = ExitShortcut()
    private var holdTimer: Cancellation?
    private var timers: [Cancellation] = []
    private var healthTimer: Cancellation?
    private var wasUnhealthy = false

    init(
        timeout: TimeInterval?, input: InputBlocking, screens: ScreenCovering,
        environment: EnvironmentGuarding, scheduler: Scheduling
    ) {
        self.timeout = timeout
        self.input = input
        self.screens = screens
        self.environment = environment
        self.scheduler = scheduler
    }

    func start() {
        guard advance(.start) else { return }
        // Arm every safety net before touching input.
        environment.begin { [weak self] in self?.end(.interrupted) }
        timers = [scheduler.after(Self.startLimit) { [weak self] in
            if self?.phase == .starting { self?.end(.inputFailed) }
        }]
        if let timeout { timers.append(scheduler.after(timeout) { [weak self] in self?.end(.timeout) }) }
        scheduleHealthCheck()
        input.start { [weak self] in self?.handle($0) }
    }

    func end(_ reason: EndReason) {
        if case .recovering = phase, reason == .quit { return finish() }
        guard advance(.end(reason)) else { return }
        cancelTimers()
        screens.uncover()

        guard [.shortcut, .settings, .timeout].contains(reason), shortcut.isKeyDown else { return finish() }
        // W is still down. Letting its repeats through could close a window in another app.
        input.releaseAfterExitKey()
        timers = [scheduler.after(Self.releaseLimit) { [weak self] in self?.finish() }]
        scheduleHealthCheck()
    }

    private func finish() {
        guard case .recovering(let reason) = phase, advance(.restored) else { return }
        cancelTimers()
        input.stop()
        environment.end()
        onFinish?(reason)
    }

    private func handle(_ event: InputEvent) {
        switch event {
        case .ready:
            if advance(.inputReady) { screens.cover() }
        case .exitKey(let key):
            if case .recovering = phase {
                if case .key(isDown: false, _, _) = key { finish() }
            } else {
                apply(shortcut.handle(key, at: scheduler.now))
            }
        case .emergency:
            end(.emergency)
        case .exitKeyReleased:
            finish()
        case .restarted:
            shortcut.reset()
            apply(.cancelled)
        case .failed:
            end(.inputFailed)
        }
    }

    private func apply(_ outcome: ExitShortcut.Outcome) {
        switch outcome {
        case .none:
            break
        case .began:
            holdTimer = scheduler.after(ExitShortcut.holdDuration) { [weak self] in
                guard let self else { return }
                self.apply(self.shortcut.check(at: self.scheduler.now))
            }
        case .cancelled:
            holdTimer?.cancel()
            holdTimer = nil
        case .completed:
            end(shortcut.wantsSettings ? .settings : .shortcut)
        }
    }

    private func scheduleHealthCheck() {
        healthTimer = scheduler.after(Self.healthInterval) { [weak self] in
            guard let self else { return }
            self.environment.heartbeat()
            // While releasing, `finish` is already on its way and a dead tap blocks nothing.
            if self.phase == .cleaning {
                if let problem = self.environment.problem { return self.end(problem) }
                // Once can be a pause that macOS is about to report, and that `InputBlocker` resumes.
                let isUnhealthy = !self.input.isHealthy
                if isUnhealthy && self.wasUnhealthy { return self.end(.inputFailed) }
                self.wasUnhealthy = isUnhealthy
            }
            self.scheduleHealthCheck()
        }
    }

    private func cancelTimers() {
        holdTimer?.cancel()
        healthTimer?.cancel()
        timers.forEach { $0.cancel() }
        (holdTimer, healthTimer, timers) = (nil, nil, [])
    }

    @discardableResult private func advance(_ event: Phase.Event) -> Bool {
        guard let next = phase.after(event) else { return false }
        phase = next
        return true
    }
}
