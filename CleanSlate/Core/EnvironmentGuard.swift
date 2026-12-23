import AppKit
import Carbon

/// Keeps the Mac awake while cleaning, and ends the session when the Mac sleeps, locks,
/// switches user, asks for a password, or takes away the permission CleanSlate depends on.
@MainActor final class EnvironmentGuard: EnvironmentGuarding {
    private var activity: NSObjectProtocol?
    private var watchdog: Watchdog?
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []

    var problem: EndReason? {
        if !Permission.isAccessibilityGranted { return .permissionLost }
        if Self.isScreenLocked { return .interrupted }
        // Key presses then bypass event taps, so they could reach a password field.
        return IsSecureEventInputEnabled() ? .secureInput : nil
    }

    func begin(onInterruption: @escaping @MainActor () -> Void) {
        watchdog = Watchdog()
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiated, .idleDisplaySleepDisabled], reason: "Cleaning the screen and keyboard")

        let workspace = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.willPowerOffNotification,
        ] {
            observe(workspace, name, onInterruption)
        }
        // Not formally documented, so the health check also looks for a locked screen.
        observe(DistributedNotificationCenter.default(), .init("com.apple.screenIsLocked"), onInterruption)
    }

    func heartbeat() { watchdog?.heartbeat() }

    func end() {
        observers.forEach { $0.center.removeObserver($0.token) }
        observers = []
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
        watchdog?.stop()
        watchdog = nil
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, _ action: @escaping @MainActor () -> Void) {
        observers.append((center, center.addObserver(forName: name, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated(action)
        }))
    }

    private static var isScreenLocked: Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }
}
