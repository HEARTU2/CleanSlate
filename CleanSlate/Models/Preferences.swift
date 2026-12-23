import Foundation

final class Preferences {
    static let minuteRange = 1...60
    private static let defaultMinutes = 10

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    /// Minutes until CleanSlate turns itself off, or nil when it stays on until someone ends it.
    var timeLimit: Int? { hasTimeLimit ? timeoutMinutes : nil }

    /// On unless someone turned it off.
    var hasTimeLimit: Bool {
        get { !defaults.bool(forKey: "noTimeLimit") }
        set { defaults.set(!newValue, forKey: "noTimeLimit") }
    }

    var timeoutMinutes: Int {
        get {
            let stored = defaults.integer(forKey: "timeoutMinutes")
            return Self.minuteRange.contains(stored) ? stored : Self.defaultMinutes
        }
        set { defaults.set(newValue, forKey: "timeoutMinutes") }
    }

    var setupComplete: Bool {
        get { defaults.bool(forKey: "setupComplete") }
        set { defaults.set(newValue, forKey: "setupComplete") }
    }

    static func describe(minutes: Int) -> String { minutes == 1 ? "1 minute" : "\(minutes) minutes" }

    /// What someone typed, with anything over an hour counted as an hour. Nil while it isn't a usable number.
    static func minutes(from text: String) -> Int? {
        // Three digits are enough to know, and can't overflow.
        let digits = text.trimmingCharacters(in: .whitespaces).drop { $0 == "0" }.prefix(3)
        return Int(digits).flatMap { $0 < 1 ? nil : min($0, minuteRange.upperBound) }
    }
}
