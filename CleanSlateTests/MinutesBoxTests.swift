import AppKit
import Testing

/// The box must never show a number other than the one CleanSlate will use.
@MainActor @Suite struct MinutesBoxTests {
    private let model = AppModel(preferences: Preferences(defaults: MemoryDefaults()))
    private let field = NSTextField(string: "10")
    private var coordinator: MinutesBox.Coordinator { .init(model: model) }

    private func type(_ text: String) {
        field.stringValue = text
        coordinator.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))
        coordinator.numberChanged(in: field)
    }

    private func finish() {
        coordinator.controlTextDidEndEditing(Notification(name: NSControl.textDidEndEditingNotification, object: field))
    }

    @Test func savesWhileTypingAndCorrectsTheTextAfterwards() {
        type("75")
        #expect(model.timeoutMinutes == 60)
        #expect(field.stringValue == "75", "text must not change under someone's fingers")
        finish()
        #expect(field.stringValue == "60")
    }

    @Test func anEmptyBoxKeepsTheLastNumber() {
        type("25")
        field.stringValue = ""
        finish()
        #expect(model.timeoutMinutes == 25)
        #expect(field.stringValue == "25")
    }

    @Test func theArrowsChangeTheBox() {
        type("75")
        model.timeoutMinutes = 59
        coordinator.numberChanged(in: field)
        #expect(field.stringValue == "59")
    }

    @Test func returnFinishesTheNumberWithoutPressingTheDefaultButton() {
        #expect(coordinator.control(field, textView: NSTextView(), doCommandBy: #selector(NSResponder.insertNewline)))
        #expect(!coordinator.control(field, textView: NSTextView(), doCommandBy: #selector(NSResponder.insertTab)))
    }
}
