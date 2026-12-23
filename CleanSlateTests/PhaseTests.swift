import CoreGraphics
import Foundation
import Testing

@Suite struct PhaseTests {
    @Test func cleaningStartsOnlyOnce() {
        #expect(Phase.ready.after(.start) == .starting)
        #expect(Phase.cleaning.after(.start) == nil)
        #expect(Phase.terminated(.timeout).after(.start) == nil)
    }

    @Test func everyActivePhaseCanRecover() {
        for phase in [Phase.starting, .cleaning] {
            #expect(phase.after(.end(.timeout)) == .recovering(.timeout))
        }
        #expect(Phase.recovering(.timeout).after(.restored) == .terminated(.timeout))
        #expect(Phase.recovering(.timeout).after(.end(.quit)) == nil)
    }
}

@Suite struct FollowUpTests {
    @Test(arguments: [EndReason.shortcut, .timeout, .emergency, .interrupted]) func anOrdinaryEndQuits(reason: EndReason) {
        #expect(FollowUp(after: reason, permissionIsMissing: false) == .quit)
    }

    @Test func theSettingsShortcutOpensSettings() {
        #expect(FollowUp(after: .settings, permissionIsMissing: false) == .settings)
    }

    @Test func aLostPermissionIsExplainedHoweverItWasNoticed() {
        #expect(FollowUp(after: .permissionLost, permissionIsMissing: true) == .permissionHelp)
        // macOS can switch the event tap off before the permission itself is checked.
        #expect(FollowUp(after: .inputFailed, permissionIsMissing: true) == .permissionHelp)
        #expect(FollowUp(after: .settings, permissionIsMissing: true) == .settings)
    }

    @Test func otherProblemsAreExplainedToo() {
        #expect(FollowUp(after: .inputFailed, permissionIsMissing: false) == .explainFailure)
        #expect(FollowUp(after: .secureInput, permissionIsMissing: false) == .explainSecureInput)
    }
}

/// Keeps values in memory. Real defaults leave a file in ~/Library/Preferences after every test run.
final class MemoryDefaults: UserDefaults {
    private var values: [String: Any] = [:]

    override func integer(forKey key: String) -> Int { values[key] as? Int ?? 0 }
    override func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    override func set(_ value: Int, forKey key: String) { values[key] = value }
    override func set(_ value: Bool, forKey key: String) { values[key] = value }
}

@Suite struct PreferencesTests {
    @Test func defaultsAreSafe() {
        let preferences = Preferences(defaults: MemoryDefaults())
        #expect(preferences.timeLimit == 10)
        #expect(!preferences.setupComplete)
    }

    @Test(arguments: [0, -5, 61, 100_000]) func anImpossibleTimeLimitFallsBackToTenMinutes(stored: Int) {
        let defaults = MemoryDefaults()
        defaults.set(stored, forKey: "timeoutMinutes")
        #expect(Preferences(defaults: defaults).timeLimit == 10)
    }

    @Test(arguments: [1, 7, 60]) func choicesPersist(minutes: Int) {
        let defaults = MemoryDefaults()
        let preferences = Preferences(defaults: defaults)
        preferences.timeoutMinutes = minutes
        preferences.setupComplete = true
        let reloaded = Preferences(defaults: defaults)
        #expect(reloaded.timeLimit == minutes)
        #expect(reloaded.setupComplete)
    }

    @Test func turningTheLimitOffRemembersTheMinutes() {
        let defaults = MemoryDefaults()
        let preferences = Preferences(defaults: defaults)
        preferences.timeoutMinutes = 25
        preferences.hasTimeLimit = false
        #expect(Preferences(defaults: defaults).timeLimit == nil)
        preferences.hasTimeLimit = true
        #expect(Preferences(defaults: defaults).timeLimit == 25)
    }

    @Test(arguments: [
        ("1", 1), ("60", 60), ("05", 5), (" 12 ", 12), ("61", 60), ("999999999999999999999999", 60),
        ("", nil), ("0", nil), ("ten", nil), ("-", nil),
    ] as [(String, Int?)])
    func readsTypedMinutes(text: String, expected: Int?) {
        #expect(Preferences.minutes(from: text) == expected)
    }
}

@MainActor @Suite struct ReminderTests {
    @Test func saysWhenCleaningEnds() {
        #expect(ReminderView.spokenText(timeLimit: 10).contains("after 10 minutes"))
        #expect(ReminderView.spokenText(timeLimit: 1).contains("after 1 minute."))
        #expect(!ReminderView.spokenText(timeLimit: nil).contains("minute"))
        #expect(ReminderView.spokenText(timeLimit: nil).contains("settings"))
    }
}

@Suite struct DisplayPlanTests {
    private let builtIn = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private let external = CGRect(x: 1440, y: 0, width: 2560, height: 1440)

    @Test func coversNewDisplaysAndUncoversMissingOnes() {
        let plan = DisplayPlan(current: [1: builtIn, 3: external], wanted: [1: builtIn, 2: external])
        #expect(plan.add == [2])
        #expect(plan.remove == [3])
        #expect(plan.move.isEmpty)
    }

    @Test func resizesACoverWhenItsDisplayChanges() {
        let plan = DisplayPlan(current: [1: builtIn], wanted: [1: external])
        #expect(plan.move == [1])
        #expect(plan.add.isEmpty && plan.remove.isEmpty)
    }
}

@Suite struct TouchBarHardwareTests {
    @Test(arguments: ["MacBookPro13,2", "MacBookPro14,3", "MacBookPro15,1", "MacBookPro16,1", "MacBookPro17,1", "Mac14,7"])
    func recognisesTouchBarModels(model: String) { #expect(TouchBarHardware.isPresent(model: model)) }

    @Test(arguments: ["MacBookPro13,1", "MacBookPro14,1", "MacBookPro18,3", "MacBookPro12,1", "MacBookAir10,1", "Mac14,2", "Macmini9,1", ""])
    func rejectsOtherModels(model: String) { #expect(!TouchBarHardware.isPresent(model: model)) }
}
