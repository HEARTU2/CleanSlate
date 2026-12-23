/// Why a cleaning session ended.
enum EndReason {
    case shortcut, settings, timeout, emergency, inputFailed, interrupted, quit
    /// macOS no longer lets CleanSlate block input.
    case permissionLost
    /// Another app turned on Secure Keyboard Entry, usually for a password.
    case secureInput
}

/// What CleanSlate does once the Mac is usable again.
enum FollowUp: Equatable {
    case quit, settings, permissionHelp, explainFailure, explainSecureInput

    init(after reason: EndReason, permissionIsMissing: Bool) {
        switch reason {
        case .settings: self = .settings
        case .permissionLost: self = .permissionHelp
        // Without the permission macOS also stops the event tap, and that can be noticed first.
        case .inputFailed: self = permissionIsMissing ? .permissionHelp : .explainFailure
        case .secureInput: self = .explainSecureInput
        case .shortcut, .timeout, .emergency, .interrupted, .quit: self = .quit
        }
    }
}

/// The states of a cleaning session. `after(_:)` returns nil for events that make no sense in a phase,
/// so an unexpected event can never move the session somewhere unsafe.
enum Phase: Equatable {
    case ready
    case starting
    case cleaning
    case recovering(EndReason)
    case terminated(EndReason)

    enum Event {
        case start
        case inputReady
        case end(EndReason)
        case restored
    }

    func after(_ event: Event) -> Phase? {
        switch (self, event) {
        case (.ready, .start): return .starting
        case (.starting, .inputReady): return .cleaning
        case (.starting, .end(let reason)), (.cleaning, .end(let reason)): return .recovering(reason)
        case (.recovering(let reason), .restored): return .terminated(reason)
        default: return nil
        }
    }
}
