import AppKit

/// An empty, black Touch Bar for the app area, including the virtual Escape key on models that have one.
///
/// macOS draws the Control Strip itself and offers no public way for an app to hide it.
final class BlankTouchBar: NSTouchBar, NSTouchBarDelegate {
    private static let blank = NSTouchBarItem.Identifier("CleanSlate.blank")

    override init() {
        super.init()
        delegate = self
        defaultItemIdentifiers = [Self.blank]
        escapeKeyReplacementItemIdentifier = Self.blank
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        let item = NSCustomTouchBarItem(identifier: identifier)
        item.view = BlackView()
        return item
    }

    private final class BlackView: NSView {
        override var intrinsicContentSize: NSSize { NSSize(width: 2000, height: 30) }
        override func draw(_ dirtyRect: NSRect) {
            NSColor.black.setFill()
            dirtyRect.fill()
        }
    }
}

enum TouchBarHardware {
    static let isPresent = isPresent(model: currentModel)

    /// macOS has no API for this. Touch Bars shipped on a fixed, discontinued set of models.
    static func isPresent(model: String) -> Bool {
        let models = ["MacBookPro13,2", "MacBookPro13,3", "MacBookPro14,2", "MacBookPro14,3", "MacBookPro17,1", "Mac14,7"]
        return models.contains(model) || model.hasPrefix("MacBookPro15,") || model.hasPrefix("MacBookPro16,")
    }

    private static var currentModel: String {
        var value = [UInt8](repeating: 0, count: 64)
        var size = value.count
        guard sysctlbyname("hw.model", &value, &size, nil, 0) == 0 else { return "" }
        return String(decoding: value.prefix { $0 != 0 }, as: UTF8.self)
    }
}
