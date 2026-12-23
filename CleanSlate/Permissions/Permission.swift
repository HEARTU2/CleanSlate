import AppKit

/// What macOS must allow before CleanSlate can block input.
///
/// Accessibility is normally the only one. Some macOS 27 systems are reported to refuse the keyboard
/// until Input Monitoring is on as well, so CleanSlate asks for that only when macOS really refuses.
enum Permission {
    case accessibility
    case inputMonitoring

    /// The first permission still needed, or nil when input can be blocked.
    static func missing(accessibility: Bool, inputMonitoring: Bool, canTapKeyboard: () -> Bool) -> Permission? {
        guard accessibility else { return .accessibility }
        return inputMonitoring || canTapKeyboard() ? nil : .inputMonitoring
    }

    /// Whether to explain that an earlier build's entry may be in the way. macOS ties the permission to one exact
    /// build unless the app has a Developer ID signature, and turning the old entry's switch on doesn't change that.
    /// It can't be detected, only suspected: the permission was there before, or the switch seems to do nothing.
    static func mayHaveOldEntry(setupComplete: Bool, requests: Int, secondsWaiting: Int) -> Bool {
        setupComplete || requests > 1 || secondsWaiting >= 20
    }

    /// The page's name under System Settings › Privacy & Security. macOS 27 renamed Accessibility twice.
    func pageName(major: Int, minor: Int) -> String {
        if self == .inputMonitoring { return "Input Monitoring" }
        if Self.usesProtectionOverride(major: major, minor: minor) { return "System & App Protection Override" }
        return major == 27 ? "Device Control and Data Access" : "Accessibility"
    }

    static func usesProtectionOverride(major: Int, minor: Int) -> Bool { (major, minor) >= (27, 3) }
}

@MainActor extension Permission {
    static var isAccessibilityGranted: Bool { AXIsProcessTrusted() }

    static var missing: Permission? {
        missing(
            accessibility: isAccessibilityGranted,
            inputMonitoring: CGPreflightListenEventAccess(),
            canTapKeyboard: canTapKeyboard)
    }

    var pageName: String {
        let system = ProcessInfo.processInfo.operatingSystemVersion
        return pageName(major: system.majorVersion, minor: system.minorVersion)
    }

    static var usesProtectionOverride: Bool {
        let system = ProcessInfo.processInfo.operatingSystemVersion
        return usesProtectionOverride(major: system.majorVersion, minor: system.minorVersion)
    }

    private static var requested: Set<Permission> = []

    /// The first request goes through macOS, which adds CleanSlate to the right list and offers to open it.
    /// After that, this opens the list directly.
    func request() {
        guard Self.requested.insert(self).inserted else { return openPage() }
        switch self {
        case .accessibility:
            // The value of kAXTrustedCheckOptionPrompt, which Swift 6 can't import safely.
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        case .inputMonitoring:
            if !CGRequestListenEventAccess() { openPage() }
        }
    }

    func openPage() {
        switch self {
        case .inputMonitoring:
            SystemSettings.open("com.apple.preference.security?Privacy_ListenEvent")
        case .accessibility where Self.usesProtectionOverride:
            // The old link may lead to the new list for assistive apps, so open the page above both.
            SystemSettings.open("com.apple.preference.security?Privacy")
        case .accessibility:
            SystemSettings.open("com.apple.preference.security?Privacy_Accessibility")
        }
    }

    /// macOS returns no tap at all when an app may not see the only events it asks for.
    /// The tap is thrown away at once and never handles an event.
    private static func canTapKeyboard() -> Bool {
        let keys = CGEventMask(1 << CGEventType.keyDown.rawValue | 1 << CGEventType.keyUp.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: keys,
            callback: { _, _, event, _ in Unmanaged.passUnretained(event) }, userInfo: nil)
        else { return false }
        CFMachPortInvalidate(tap)
        return true
    }
}

@MainActor enum SystemSettings {
    static func open(_ page: String) {
        guard let url = URL(string: "x-apple.systempreferences:\(page)") else { return }
        NSWorkspace.shared.open(url)
    }

    static func openKeyboard() { open("com.apple.Keyboard-Settings.extension") }
}
