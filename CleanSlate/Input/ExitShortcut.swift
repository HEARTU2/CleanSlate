import Carbon
import Foundation

/// The only keys CleanSlate ever looks at while cleaning: W, and whether Command and Shift are down.
enum ExitKeyEvent: Equatable {
    case modifiers(CGEventFlags)
    case key(isDown: Bool, isRepeat: Bool, modifiers: CGEventFlags)
}

/// Detects Command-W held for three seconds, from real key-down and key-up state.
///
/// Other keys are ignored on purpose: a stuck key or Caps Lock must not prevent leaving. For the same
/// reason Shift never interrupts the hold. It only decides, at the end, whether settings open.
struct ExitShortcut {
    static let holdDuration: TimeInterval = 3

    enum Outcome { case none, began, cancelled, completed }

    private(set) var isKeyDown = false
    private var modifiers: CGEventFlags = []
    private var heldSince: TimeInterval?

    var wantsSettings: Bool { modifiers.contains(.maskShift) }

    mutating func handle(_ event: ExitKeyEvent, at now: TimeInterval) -> Outcome {
        switch event {
        case .modifiers(let current):
            modifiers = current
        case .key(let isDown, let isRepeat, let current):
            modifiers = current
            // A repeat is not a press: W may have been held since before cleaning began.
            if !isRepeat { isKeyDown = isDown }
        }

        let isHeld = isKeyDown && modifiers.contains(.maskCommand)
        if isHeld, heldSince == nil {
            heldSince = now
            return .began
        }
        if !isHeld, heldSince != nil {
            let outcome = check(at: now)
            heldSince = nil
            return outcome == .completed ? .completed : .cancelled
        }
        return .none
    }

    func check(at now: TimeInterval) -> Outcome {
        // A millisecond of tolerance: timers may fire a hair early on another clock.
        guard let heldSince, now - heldSince >= Self.holdDuration - 0.001 else { return .none }
        return .completed
    }

    mutating func reset() { self = ExitShortcut() }
}

/// Finds which physical key types W, so the shortcut works on AZERTY, Dvorak and other layouts.
@MainActor enum ExitKey {
    private static let ansiW = Int64(kVK_ANSI_W)

    static var currentCode: Int64 {
        let current = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue()
        let latin = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue()
        return current.flatMap(code) ?? latin.flatMap(code) ?? ansiW
    }

    static func code(forLayoutID id: String) -> Int64? {
        let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
        let sources = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return sources?.first.flatMap(code)
    }

    private static func code(in source: TISInputSource) -> Int64? {
        guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        return data.withUnsafeBytes { bytes in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            let candidates = [ansiW] + (0..<128)
            return candidates.first { typedCharacter(for: UInt16($0), in: layout) == "w" }
        }
    }

    private static func typedCharacter(for key: UInt16, in layout: UnsafePointer<UCKeyboardLayout>) -> String {
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        UCKeyTranslate(
            layout, key, UInt16(kUCKeyActionDown), UInt32(cmdKey >> 8), UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, characters.count, &length, &characters)
        return String(utf16CodeUnits: characters, count: length).lowercased()
    }
}
