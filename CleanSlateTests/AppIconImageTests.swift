import AppKit
import SwiftUI
import Testing

@MainActor @Suite struct AppIconImageTests {
    /// On macOS 26, only AppKit's own image view keeps up with the icon style. SwiftUI's `Image` keeps the first one.
    @Test func usesAnImageViewThatFollowsTheDock() throws {
        let host = NSHostingView(rootView: AppIconImage(size: 176))
        host.frame = NSRect(x: 0, y: 0, width: 300, height: 300)
        host.layoutSubtreeIfNeeded()
        let view = try #require(firstImageView(in: host))
        #expect(view.frame.size == NSSize(width: 176, height: 176))
        #expect(view.image?.isValid == true)
    }

    private func firstImageView(in view: NSView) -> NSImageView? {
        (view as? NSImageView) ?? view.subviews.lazy.compactMap(firstImageView).first
    }
}
