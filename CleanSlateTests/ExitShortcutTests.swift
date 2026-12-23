import CoreGraphics
import Testing

@Suite struct ExitShortcutTests {
    private let commandDown = ExitKeyEvent.modifiers(.maskCommand)
    private let commandUp = ExitKeyEvent.modifiers([])
    private let wDown = ExitKeyEvent.key(isDown: true, isRepeat: false, modifiers: .maskCommand)
    private let wUp = ExitKeyEvent.key(isDown: false, isRepeat: false, modifiers: .maskCommand)
    private let wRepeat = ExitKeyEvent.key(isDown: true, isRepeat: true, modifiers: .maskCommand)

    @Test func completesOnlyAfterThreeSeconds() {
        var shortcut = ExitShortcut()
        #expect(shortcut.handle(commandDown, at: 100) == .none)
        #expect(shortcut.handle(wDown, at: 100.5) == .began)
        #expect(shortcut.check(at: 103.4) == .none)
        #expect(shortcut.check(at: 103.5) == .completed)
    }

    @Test func releasingWEarlyResetsTheTimer() {
        var shortcut = ExitShortcut()
        _ = shortcut.handle(commandDown, at: 0)
        _ = shortcut.handle(wDown, at: 0)
        #expect(shortcut.handle(wUp, at: 2.9) == .cancelled)
        #expect(shortcut.check(at: 10) == .none)
        // A second attempt starts from zero.
        #expect(shortcut.handle(wDown, at: 11) == .began)
        #expect(shortcut.check(at: 13.9) == .none)
        #expect(shortcut.check(at: 14) == .completed)
    }

    @Test func releasingCommandEarlyResetsTheTimer() {
        var shortcut = ExitShortcut()
        _ = shortcut.handle(commandDown, at: 0)
        _ = shortcut.handle(wDown, at: 0)
        #expect(shortcut.handle(commandUp, at: 1) == .cancelled)
        #expect(shortcut.check(at: 5) == .none)
        // W is still physically held, so pressing Command again restarts the hold.
        #expect(shortcut.handle(commandDown, at: 6) == .began)
        #expect(shortcut.check(at: 8.9) == .none)
        #expect(shortcut.check(at: 9) == .completed)
    }

    @Test func repeatedKeyDownEventsNeitherRestartNorStartTheTimer() {
        var shortcut = ExitShortcut()
        _ = shortcut.handle(commandDown, at: 0)
        #expect(shortcut.handle(wRepeat, at: 0) == .none, "a repeat is not a press")
        #expect(shortcut.check(at: 5) == .none)

        #expect(shortcut.handle(wDown, at: 10) == .began)
        for tick in 1...29 {
            #expect(shortcut.handle(wRepeat, at: 10 + Double(tick) * 0.1) == .none)
        }
        #expect(shortcut.check(at: 13) == .completed)
    }

    @Test func repeatWithoutCommandCancelsAMissedCommandRelease() {
        var shortcut = ExitShortcut()
        _ = shortcut.handle(wDown, at: 0)
        #expect(shortcut.handle(.key(isDown: true, isRepeat: true, modifiers: []), at: 1) == .cancelled)
        #expect(shortcut.check(at: 5) == .none)
    }

    @Test func releaseAfterTheDeadlineStillCounts() {
        // The key-up can be delivered before a late timer.
        var shortcut = ExitShortcut()
        _ = shortcut.handle(wDown, at: 0)
        #expect(shortcut.handle(wUp, at: 3.01) == .completed)
    }

    @Test func resetForgetsHeldKeys() {
        var shortcut = ExitShortcut()
        _ = shortcut.handle(wDown, at: 0)
        shortcut.reset()
        #expect(shortcut.check(at: 5) == .none)
        #expect(shortcut.handle(commandDown, at: 5) == .none)
    }

    @Test func shiftDecidesWhatHappensButNeverPreventsLeaving() {
        var shortcut = ExitShortcut()
        _ = shortcut.handle(.key(isDown: true, isRepeat: false, modifiers: [.maskCommand, .maskShift]), at: 0)
        #expect(shortcut.wantsSettings)
        // A wet keyboard can press Shift by itself. The three seconds must keep running.
        #expect(shortcut.handle(.modifiers(.maskCommand), at: 1) == .none)
        #expect(!shortcut.wantsSettings)
        #expect(shortcut.handle(.modifiers([.maskCommand, .maskShift]), at: 2) == .none)
        #expect(shortcut.check(at: 3) == .completed)
        #expect(shortcut.wantsSettings)
    }
}
