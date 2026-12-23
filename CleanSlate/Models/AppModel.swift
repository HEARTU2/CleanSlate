import SwiftUI

/// What the setup and settings windows show and can do.
@MainActor final class AppModel: ObservableObject {
    let preferences: Preferences
    var startCleaning: () -> Void = {}
    var showSetup: () -> Void = {}
    var showPermissionHelp: () -> Void = {}

    @Published var hasTimeLimit: Bool { didSet { preferences.hasTimeLimit = hasTimeLimit } }
    @Published var timeoutMinutes: Int { didSet { preferences.timeoutMinutes = timeoutMinutes } }
    /// Up to date after `refreshPermission()`, which runs before anything depends on it.
    @Published private(set) var missingPermission: Permission?

    var timeLimit: Int? { hasTimeLimit ? timeoutMinutes : nil }

    init(preferences: Preferences) {
        self.preferences = preferences
        hasTimeLimit = preferences.hasTimeLimit
        timeoutMinutes = preferences.timeoutMinutes
    }

    func refreshPermission() {
        let missing = Permission.missing
        if missing != missingPermission { missingPermission = missing }
    }

    func finishSetupAndStart() {
        preferences.setupComplete = true
        startCleaning()
    }
}
