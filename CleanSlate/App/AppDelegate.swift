import SwiftUI

/// Opens straight into cleaning, or into setup or settings when needed, and quits afterwards.
@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = AppModel(preferences: Preferences())
    private var session: CleaningSession?
    private var window: NSWindow?

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Being reopened at login would black out the screen unexpectedly.
        NSApp.disableRelaunchOnLogin()
        NSApp.mainMenu = MainMenu.make(settings: #selector(showSettings), target: self)
        model.startCleaning = { [weak self] in self?.startCleaning() }
        model.showSetup = { [weak self] in self?.showSetup(page: .welcome) }
        model.showPermissionHelp = { [weak self] in self?.showSetup(page: .permission) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        CommandLine.arguments.contains("--settings") ? showSettings() : startCleaning()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if session == nil { model.refreshPermission() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { session == nil }

    func applicationWillTerminate(_ notification: Notification) { session?.end(.quit) }

    private func startCleaning() {
        guard session == nil else { return }
        guard model.preferences.setupComplete else { return showSetup(page: .welcome) }
        model.refreshPermission()
        guard model.missingPermission == nil else { return showSetup(page: .permission) }

        let timeLimit = model.preferences.timeLimit
        let session = CleaningSession(
            timeout: timeLimit.map { TimeInterval($0 * 60) },
            input: InputBlocker(),
            screens: Blackout(timeLimit: timeLimit),
            environment: EnvironmentGuard(),
            scheduler: MainScheduler())
        self.session = session
        session.onFinish = { [weak self] in self?.finish($0) }
        window?.orderOut(nil)
        session.start()
    }

    private func finish(_ reason: EndReason) {
        guard reason != .quit else { return }
        model.refreshPermission()
        switch FollowUp(after: reason, permissionIsMissing: model.missingPermission != nil) {
        case .settings:
            session = nil
            return showSettings()
        case .permissionHelp:
            session = nil
            return showSetup(page: .permission)
        case .explainFailure:
            showAlert(
                "Cleaning stopped",
                "CleanSlate couldn’t block input reliably, so it gave control back to you. Open it again to retry. If this keeps happening, turn CleanSlate off and on again in System Settings.")
        case .explainSecureInput:
            showAlert(
                "Another app is protecting the keyboard",
                "A password prompt or an app such as Terminal is using secure keyboard entry, which hides key presses from CleanSlate. Close it, then open CleanSlate again.")
        case .quit:
            break
        }
        NSApp.terminate(nil)
    }

    private func showAlert(_ message: String, _ details: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = details
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func showSetup(page: SetupView.Page) {
        // Setup itself starts at the welcome page. Only a lost permission leads straight here.
        show(SetupView(model: model, page: page, isRepair: page == .permission), title: "CleanSlate Setup", hidesTitle: true)
    }

    @objc private func showSettings() {
        guard session == nil else { return }
        show(SettingsView(model: model), title: "CleanSlate Settings", hidesTitle: false)
    }

    private func show(_ view: some View, title: String, hidesTitle: Bool) {
        // Not left to `applicationDidBecomeActive`: the window must never claim a permission that is missing.
        model.refreshPermission()
        // Cleaning takes CleanSlate out of the Dock.
        NSApp.setActivationPolicy(.regular)
        let window = self.window ?? NSWindow(contentRect: .zero, styleMask: [], backing: .buffered, defer: true)
        window.styleMask = hidesTitle ? [.titled, .closable, .fullSizeContentView] : [.titled, .closable]
        window.titlebarAppearsTransparent = hidesTitle
        window.titleVisibility = hidesTitle ? .hidden : .visible
        window.isMovableByWindowBackground = hidesTitle
        window.isReleasedWhenClosed = false
        window.title = title
        window.contentViewController = NSHostingController(rootView: view)
        window.center()
        window.makeKeyAndOrderFront(nil)
        // Otherwise the number box takes the keyboard, and Return no longer means the blue button.
        window.makeFirstResponder(nil)
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
    }
}

@MainActor enum MainMenu {
    static func make(settings: Selector, target: AnyObject) -> NSMenu {
        let app = NSMenu()
        app.addItem(withTitle: "About CleanSlate", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: "Settings…", action: settings, keyEquivalent: ",").target = target
        app.addItem(.separator())
        app.addItem(withTitle: "Hide CleanSlate", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit CleanSlate", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let window = NSMenu(title: "Window")
        window.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        window.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")

        let main = NSMenu()
        for menu in [app, window] {
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        return main
    }
}
