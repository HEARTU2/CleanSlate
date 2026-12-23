import AppKit

/// The short "how to leave" note shown at the start of every session.
/// Plain AppKit, so a normal launch never loads any SwiftUI.
final class ReminderView: NSStackView {
    static func spokenText(timeLimit: Int?) -> String {
        "Cleaning started. Hold Command W for 3 seconds to exit. \(ending(timeLimit)). Hold Shift Command W for settings."
    }

    private static func ending(_ timeLimit: Int?) -> String {
        guard let timeLimit else { return "CleanSlate stays on until you exit" }
        return "CleanSlate turns itself off after \(Preferences.describe(minutes: timeLimit))"
    }

    init(timeLimit: Int?) {
        super.init(frame: .zero)

        let keys = NSStackView(views: [Self.keycap("⌘"), Self.keycap("W")])
        keys.spacing = 8
        let title = Self.label("Hold for 3 seconds to exit", size: 20, weight: .medium, white: 0.92)
        let ending = Self.label(Self.ending(timeLimit), size: 13, weight: .regular, white: 0.55)
        let settings = Self.label("For settings, hold ⇧⌘W instead", size: 13, weight: .regular, white: 0.55)

        orientation = .vertical
        spacing = 6
        [keys, title, ending, settings].forEach(addArrangedSubview)
        setCustomSpacing(20, after: keys)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func center(in size: NSSize) {
        let fitting = fittingSize
        frame = NSRect(
            x: ((size.width - fitting.width) / 2).rounded(), y: ((size.height - fitting.height) / 2).rounded(),
            width: fitting.width, height: fitting.height)
        autoresizingMask = [.minXMargin, .maxXMargin, .minYMargin, .maxYMargin]
    }

    private static func label(_ text: String, size: CGFloat, weight: NSFont.Weight, white: CGFloat) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: size, weight: weight)
        label.textColor = NSColor(white: white, alpha: 1)
        return label
    }

    private static func keycap(_ symbol: String) -> NSView {
        let label = label(symbol, size: 22, weight: .medium, white: 0.92)
        let cap = NSView()
        cap.wantsLayer = true
        cap.layer?.cornerRadius = 10
        cap.layer?.cornerCurve = .continuous
        cap.layer?.borderWidth = 1
        cap.layer?.borderColor = NSColor(white: 1, alpha: 0.22).cgColor
        cap.layer?.backgroundColor = NSColor(white: 1, alpha: 0.08).cgColor
        cap.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            cap.widthAnchor.constraint(equalToConstant: 52), cap.heightAnchor.constraint(equalToConstant: 52),
            label.centerXAnchor.constraint(equalTo: cap.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: cap.centerYAnchor),
        ])
        return cap
    }
}
