import Carbon
import CoreGraphics

/// Decides what happens to each input event. Pure and allocation-free, so the event tap stays fast.
///
/// Privacy: only the exit shortcut and Force Quit ever produce a signal. Every other event is
/// dropped without its contents leaving this function.
struct InputFilter {
    enum Mode {
        case blocking
        /// The session is over; only the still-held exit key is blocked.
        case releasing
    }

    enum Signal: Equatable { case exitKey(ExitKeyEvent), emergency, exitKeyReleased }

    struct Decision: Equatable {
        let suppress: Bool
        let signal: Signal?
    }

    /// `NX_SYSDEFINED`: media keys, but also the power button.
    static let systemDefined = CGEventType(rawValue: 14)!
    /// `NX_SUBTYPE_POWER_KEY`, `SLEEP_EVENT`, `RESTART_EVENT` and `SHUTDOWN_EVENT`.
    private static let powerSubtypes = [1, 11, 12, 13]

    let exitKeyCode: Int64
    var mode = Mode.blocking

    init(exitKeyCode: Int64) { self.exitKeyCode = exitKeyCode }

    func decide(
        type: CGEventType, keyCode: Int64, isRepeat: Bool, flags: CGEventFlags, systemSubtype: Int?
    ) -> Decision {
        let isExitKey = (type == .keyDown || type == .keyUp) && keyCode == exitKeyCode

        if mode == .releasing {
            guard isExitKey else { return Decision(suppress: false, signal: nil) }
            // A new press means the release was missed. This one is ordinary typing.
            if type == .keyDown, !isRepeat { return Decision(suppress: false, signal: .exitKeyReleased) }
            return Decision(suppress: true, signal: type == .keyUp ? .exitKeyReleased : nil)
        }

        let modifiers = flags.intersection([.maskCommand, .maskShift])
        if isExitKey {
            return Decision(suppress: true, signal: .exitKey(
                .key(isDown: type == .keyDown, isRepeat: isRepeat, modifiers: modifiers)))
        }
        if type == .flagsChanged {
            return Decision(suppress: true, signal: .exitKey(.modifiers(modifiers)))
        }
        if type == .keyDown, keyCode == Int64(kVK_Escape), !isRepeat,
           flags.intersection([.maskCommand, .maskAlternate, .maskControl, .maskShift]) == [.maskCommand, .maskAlternate] {
            return Decision(suppress: false, signal: .emergency)
        }
        if type == Self.systemDefined, let systemSubtype, Self.powerSubtypes.contains(systemSubtype) {
            return Decision(suppress: false, signal: nil)
        }
        return Decision(suppress: true, signal: nil)
    }
}

/// Allows a paused event tap to be resumed, but not to fail over and over.
struct TapRetryLimit {
    private var recent: [Double] = []

    mutating func shouldRetry(at now: Double) -> Bool {
        recent.removeAll { now - $0 > 10 }
        recent.append(now)
        return recent.count <= 2
    }
}
