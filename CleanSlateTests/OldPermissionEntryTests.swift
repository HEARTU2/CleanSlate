import Testing

/// macOS keeps the entry of an earlier build in its list. Its switch turns on but does nothing.
@Suite struct OldPermissionEntryTests {
    @Test func staysQuietWhileSomeoneTurnsTheSwitchOnForTheFirstTime() {
        #expect(!Permission.mayHaveOldEntry(setupComplete: false, requests: 1, secondsWaiting: 5))
    }

    @Test func helpsWhenTheSwitchHasNoEffect() {
        #expect(Permission.mayHaveOldEntry(setupComplete: false, requests: 1, secondsWaiting: 20))
        #expect(Permission.mayHaveOldEntry(setupComplete: false, requests: 0, secondsWaiting: 20))
        #expect(Permission.mayHaveOldEntry(setupComplete: false, requests: 2, secondsWaiting: 0))
    }

    @Test func helpsAtOnceAfterAnUpdate() {
        #expect(Permission.mayHaveOldEntry(setupComplete: true, requests: 0, secondsWaiting: 0))
    }
}
