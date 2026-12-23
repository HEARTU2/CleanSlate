import AppKit

/// Covers every connected display in true black, hides the pointer and blanks the Touch Bar.
@MainActor final class Blackout: ScreenCovering {
    private let timeLimit: Int?
    private var windows: [CGDirectDisplayID: BlackWindow] = [:]
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []

    init(timeLimit: Int?) { self.timeLimit = timeLimit }

    func cover() {
        // Only an accessory app can reliably cover another app's full-screen Space.
        NSApp.setActivationPolicy(.accessory)
        // Force Quit, log out and shut down are deliberately left available.
        NSApp.presentationOptions = [.hideDock, .hideMenuBar, .disableProcessSwitching, .disableHideApplication]
        NSApp.activate(ignoringOtherApps: true)
        updateWindows()
        NSCursor.hide()
        CGAssociateMouseAndMouseCursorPosition(0)

        observe(NSApplication.didChangeScreenParametersNotification) { $0.updateWindows() }
        observe(NSApplication.didResignActiveNotification) { $0.raise() }
        observe(NSWorkspace.activeSpaceDidChangeNotification, from: NSWorkspace.shared.notificationCenter) { $0.raise() }

        // On every display, because any of them may be the one in view. VoiceOver says it once.
        windows.values.forEach { $0.showReminder(timeLimit: timeLimit) }
        NSApp.keyWindow.map { window in
            NSAccessibility.post(element: window, notification: .announcementRequested, userInfo: [
                .announcement: ReminderView.spokenText(timeLimit: timeLimit),
                .priority: NSAccessibilityPriorityLevel.high.rawValue,
            ])
        }
    }

    func uncover() {
        guard !observers.isEmpty else { return }
        observers.forEach { $0.center.removeObserver($0.token) }
        observers = []
        CGAssociateMouseAndMouseCursorPosition(1)
        NSCursor.unhide()
        windows.values.forEach { $0.orderOut(nil) }
        windows = [:]
        NSApp.presentationOptions = []
    }

    private func updateWindows() {
        let wanted = Dictionary(NSScreen.screens.compactMap { screen in screen.displayID.map { ($0, screen.frame) } }) { first, _ in first }
        let plan = DisplayPlan(current: windows.mapValues(\.frame), wanted: wanted)

        for id in plan.remove { windows.removeValue(forKey: id)?.orderOut(nil) }
        for id in plan.move { wanted[id].map { windows[id]?.setFrame($0, display: true) } }
        for id in plan.add {
            guard let frame = wanted[id] else { continue }
            let window = BlackWindow(frame: frame)
            windows[id] = window
            window.orderFrontRegardless()
        }
        // The key window receives stray key presses and supplies the blank Touch Bar.
        if !windows.values.contains(where: \.isKeyWindow) {
            let primary = NSScreen.screens.first?.displayID.flatMap { windows[$0] }
            (primary ?? windows.values.first)?.makeKeyAndOrderFront(nil)
        }
    }

    private func raise() {
        NSApp.activate(ignoringOtherApps: true)
        windows.values.forEach { $0.orderFrontRegardless() }
    }

    private func observe(
        _ name: Notification.Name, from center: NotificationCenter = .default,
        _ action: @escaping @MainActor (Blackout) -> Void
    ) {
        observers.append((center, center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self.map(action) }
        }))
    }
}

final class BlackWindow: NSWindow {
    init(frame: NSRect) {
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        backgroundColor = .black
        isOpaque = true
        hasShadow = false
        animationBehavior = .none
        isReleasedWhenClosed = false
        level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        setFrame(frame, display: false)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func makeTouchBar() -> NSTouchBar? { BlankTouchBar() }
    /// Without this, macOS nudges the window below the menu bar or the camera housing.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    // Keys that reach the window are meant for nobody: ignore them without the alert sound.
    override func keyDown(with event: NSEvent) {}
    override func performKeyEquivalent(with event: NSEvent) -> Bool { true }

    /// Shows how to leave, then fades to pure black and removes itself.
    func showReminder(timeLimit: Int?) {
        let reminder = ReminderView(timeLimit: timeLimit)
        contentView?.addSubview(reminder)
        reminder.center(in: frame.size)
        reminder.alphaValue = 0
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.5
            reminder.animator().alphaValue = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 1
                reminder.animator().alphaValue = 0
            }, completionHandler: { MainActor.assumeIsolated { reminder.removeFromSuperview() } })
        }
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}
