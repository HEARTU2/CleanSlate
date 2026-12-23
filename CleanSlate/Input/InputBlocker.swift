import AppKit

/// Blocks keyboard, mouse and trackpad input with an event tap that belongs to this process.
///
/// The tap runs on the main run loop deliberately. If the app ever hangs, macOS notices the
/// unresponsive tap and disables it; if the app exits or crashes, the tap disappears with it.
@MainActor final class InputBlocker: InputBlocking {
    /// Marks the one harmless event CleanSlate sends itself to prove that blocking works.
    private static let probeMarker = Int64.random(in: 1...Int64(Int32.max))

    private var filter = InputFilter(exitKeyCode: 0)
    private var retries = TapRetryLimit()
    private var handler: ((InputEvent) -> Void)?
    private var tap: CFMachPort?
    private var localMonitor: Any?

    var isHealthy: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    func start(handler: @escaping (InputEvent) -> Void) {
        self.handler = handler
        filter = InputFilter(exitKeyCode: ExitKey.currentCode)

        // Without permission macOS may create a tap that silently omits the keyboard.
        guard Permission.missing == nil,
              let tap = CGEvent.tapCreate(
                tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                eventsOfInterest: ~0, callback: inputBlockerCallback,
                userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return send(.failed) }

        self.tap = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        monitorOwnKeyEvents()
        sendProbe()
    }

    func releaseAfterExitKey() { filter.mode = .releasing }

    func stop() {
        handler = nil
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        tap = nil
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        localMonitor = nil
    }

    /// Returns true when the event must not reach the rest of the system.
    fileprivate func shouldSuppress(_ event: CGEvent, type: CGEventType) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            resumeTap()
            return false
        }
        if event.getIntegerValueField(.eventSourceUserData) == Self.probeMarker {
            send(.ready)
            return true
        }

        let isKey = type == .keyDown || type == .keyUp
        let decision = filter.decide(
            type: type,
            keyCode: isKey ? event.getIntegerValueField(.keyboardEventKeycode) : 0,
            isRepeat: isKey && event.getIntegerValueField(.keyboardEventAutorepeat) != 0,
            flags: event.flags,
            systemSubtype: type == InputFilter.systemDefined ? NSEvent(cgEvent: event).map { Int($0.subtype.rawValue) } : nil)

        switch decision.signal {
        case .exitKey(let key): send(.exitKey(key))
        case .emergency: send(.emergency)
        case .exitKeyReleased: send(.exitKeyReleased)
        case nil: break
        }
        return decision.suppress
    }

    /// Handlers run after the tap callback returns, keeping the callback short.
    private func send(_ event: InputEvent) {
        DispatchQueue.main.async { [weak self] in self?.handler?(event) }
    }

    private func resumeTap() {
        guard let tap, retries.shouldRetry(at: ProcessInfo.processInfo.systemUptime) else { return send(.failed) }
        CGEvent.tapEnable(tap: tap, enable: true)
        send(isHealthy ? .restarted : .failed)
    }

    private func sendProbe() {
        guard let location = CGEvent(source: nil)?.location,
              let probe = CGEvent(
                mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: location, mouseButton: .left)
        else { return send(.failed) }
        probe.setIntegerValueField(.eventSourceUserData, value: Self.probeMarker)
        probe.post(tap: .cghidEventTap)
    }

    /// While Secure Keyboard Entry is on, macOS hides key events from event taps and delivers them to the
    /// app with keyboard focus. `EnvironmentGuard` ends the session within a second; until then, this
    /// handles the ones that reach CleanSlate.
    private func monitorOwnKeyEvents() {
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            guard let self, let cgEvent = event.cgEvent else { return event }
            return self.shouldSuppress(cgEvent, type: cgEvent.type) ? nil : event
        }
    }
}

private func inputBlockerCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, context: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let context else { return Unmanaged.passUnretained(event) }
    let suppress = MainActor.assumeIsolated {
        Unmanaged<InputBlocker>.fromOpaque(context).takeUnretainedValue().shouldSuppress(event, type: type)
    }
    return suppress ? nil : Unmanaged.passUnretained(event)
}
