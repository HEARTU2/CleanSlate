import CoreGraphics
import Testing

@Suite struct InputFilterTests {
    private let w: Int64 = 13
    private let escape: Int64 = 53

    private func decide(
        _ filter: InputFilter, _ type: CGEventType, key: Int64 = 0,
        isRepeat: Bool = false, flags: CGEventFlags = []
    ) -> InputFilter.Decision {
        filter.decide(type: type, keyCode: key, isRepeat: isRepeat, flags: flags, systemSubtype: nil)
    }

    @Test func blocksOrdinaryInputWithoutReportingWhatItWas() {
        let filter = InputFilter(exitKeyCode: w)
        let types: [CGEventType] = [
            .keyDown, .keyUp, .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
            .mouseMoved, .leftMouseDragged, .rightMouseDragged, .scrollWheel,
            .otherMouseDown, .otherMouseUp, .otherMouseDragged, .tabletPointer, .tabletProximity,
            CGEventType(rawValue: 29)!, CGEventType(rawValue: 30)!, // trackpad gestures
        ]
        for type in types {
            #expect(decide(filter, type) == .init(suppress: true, signal: nil), "\(type.rawValue)")
        }
    }

    @Test(arguments: [Int64(48), 49, 12, 160]) // Tab, Space, Q, Mission Control
    func blocksSystemShortcuts(key: Int64) {
        let filter = InputFilter(exitKeyCode: w)
        #expect(decide(filter, .keyDown, key: key, flags: .maskCommand) == .init(suppress: true, signal: nil))
    }

    @Test func reportsAndBlocksTheExitShortcut() {
        let filter = InputFilter(exitKeyCode: w)
        #expect(decide(filter, .flagsChanged, key: 55, flags: .maskCommand)
            == .init(suppress: true, signal: .exitKey(.modifiers(.maskCommand))))
        #expect(decide(filter, .flagsChanged, key: 54, flags: [])
            == .init(suppress: true, signal: .exitKey(.modifiers([]))))
        #expect(decide(filter, .keyDown, key: w, isRepeat: true, flags: .maskCommand)
            == .init(suppress: true, signal: .exitKey(.key(isDown: true, isRepeat: true, modifiers: .maskCommand))))
        #expect(decide(filter, .keyUp, key: w)
            == .init(suppress: true, signal: .exitKey(.key(isDown: false, isRepeat: false, modifiers: []))))
    }

    @Test func reportsOnlyTheModifiersItNeeds() {
        let filter = InputFilter(exitKeyCode: w)
        let everything: CGEventFlags = [.maskCommand, .maskShift, .maskAlternate, .maskControl, .maskAlphaShift]
        #expect(decide(filter, .flagsChanged, key: 56, flags: everything).signal
            == .exitKey(.modifiers([.maskCommand, .maskShift])))
    }

    @Test func forceQuitShortcutAlwaysReachesMacOS() {
        let filter = InputFilter(exitKeyCode: w)
        #expect(decide(filter, .keyDown, key: escape, flags: [.maskCommand, .maskAlternate])
            == .init(suppress: false, signal: .emergency))
    }

    @Test func escapeWithOtherModifiersIsNotAnEmergency() {
        let filter = InputFilter(exitKeyCode: w)
        for flags: CGEventFlags in [[], .maskCommand, .maskAlternate, [.maskCommand, .maskAlternate, .maskControl]] {
            #expect(decide(filter, .keyDown, key: escape, flags: flags) == .init(suppress: true, signal: nil))
        }
    }

    @Test func powerEventsPassWhileMediaKeysAreBlocked() {
        let filter = InputFilter(exitKeyCode: w)
        let system = CGEventType(rawValue: 14)!
        func verdict(_ subtype: Int?) -> Bool {
            filter.decide(type: system, keyCode: 0, isRepeat: false, flags: [], systemSubtype: subtype).suppress
        }
        for power in [1, 11, 12, 13] { #expect(verdict(power) == false) }
        #expect(verdict(8), "brightness, volume and media keys")
        #expect(verdict(nil))
    }

    @Test func afterExitOnlyTheHeldWIsBlocked() {
        var filter = InputFilter(exitKeyCode: w)
        filter.mode = .releasing
        #expect(decide(filter, .keyDown, key: w, isRepeat: true, flags: .maskCommand) == .init(suppress: true, signal: nil))
        #expect(decide(filter, .keyUp, key: w) == .init(suppress: true, signal: .exitKeyReleased))
        // A fresh press means the release was missed; this one is typing.
        #expect(decide(filter, .keyDown, key: w) == .init(suppress: false, signal: .exitKeyReleased))
        #expect(decide(filter, .keyDown, key: 12) == .init(suppress: false, signal: nil))
        #expect(decide(filter, .leftMouseDown) == .init(suppress: false, signal: nil))
        #expect(decide(filter, .flagsChanged, key: 55) == .init(suppress: false, signal: nil))
    }

    @Test func tapIsReEnabledOnceButNotForever() {
        var retries = TapRetryLimit()
        let quickFailures = [0.0, 1, 2].map { retries.shouldRetry(at: $0) }
        #expect(quickFailures == [true, true, false], "a third failure within ten seconds is unrecoverable")

        var spaced = TapRetryLimit()
        let rareFailures = [0.0, 11, 22, 33].map { spaced.shouldRetry(at: $0) }
        #expect(rareFailures == [true, true, true, true])
    }

    @Test(arguments: [
        ("com.apple.keylayout.US", 13), ("com.apple.keylayout.French", 6),
        ("com.apple.keylayout.Dvorak", 43), ("com.apple.keylayout.DVORAK-QWERTYCMD", 13),
    ])
    @MainActor func findsWOnTheUsersKeyboardLayout(layout: String, expected: Int64) {
        #expect(ExitKey.code(forLayoutID: layout) == expected)
    }
}
