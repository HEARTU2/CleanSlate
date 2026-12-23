import SwiftUI

/// The number box and arrows for the time limit, shared by setup and settings.
struct MinutesField: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 6) {
            MinutesBox(model: model).frame(width: 48)
            Stepper("Minutes", value: $model.timeoutMinutes, in: Preferences.minuteRange).labelsHidden()
            Text(model.timeoutMinutes == 1 ? "minute" : "minutes").frame(width: 54, alignment: .leading)
        }
        .disabled(!model.hasTimeLimit)
    }
}

/// AppKit's text field. SwiftUI's keeps showing what was typed after the number has been corrected.
struct MinutesBox: NSViewRepresentable {
    @ObservedObject var model: AppModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(string: String(model.timeoutMinutes))
        field.alignment = .right
        field.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        field.setAccessibilityLabel("Minutes")
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        field.isEnabled = context.environment.isEnabled
        context.coordinator.numberChanged(in: field)
    }

    @MainActor final class Coordinator: NSObject, NSTextFieldDelegate {
        private let model: AppModel

        init(model: AppModel) { self.model = model }

        func numberChanged(in field: NSTextField) {
            // Not while the number only echoes what is being typed.
            if Preferences.minutes(from: field.stringValue) != model.timeoutMinutes { showSaved(in: field) }
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            if let typed = Preferences.minutes(from: field.stringValue) { model.timeoutMinutes = typed }
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            if let field = notification.object as? NSTextField { showSaved(in: field) }
        }

        /// Return only finishes the number. Otherwise it would also press the window's default button.
        func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
            guard command == #selector(NSResponder.insertNewline) else { return false }
            control.window?.makeFirstResponder(nil)
            return true
        }

        private func showSaved(in field: NSTextField) { field.stringValue = String(model.timeoutMinutes) }
    }
}

/// The time limit as part of an hour.
struct TimeLimitDial: View {
    let minutes: Int?

    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.1), lineWidth: 10)
            Circle()
                .trim(from: 0, to: Double(minutes ?? 0) / 60)
                .stroke(.tint, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if let minutes {
                Text(String(minutes)).font(.system(size: 48, weight: .semibold)).monospacedDigit()
            } else {
                Image(systemName: "infinity").font(.system(size: 44, weight: .medium)).foregroundStyle(.secondary)
            }
        }
        .frame(width: 140, height: 140)
        .animation(.easeOut(duration: 0.2), value: minutes)
        .accessibilityHidden(true)
    }
}
