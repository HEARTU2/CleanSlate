import SwiftUI

/// CleanSlate's own icon. On macOS 26 and later, AppKit's image view redraws it whenever the icon style, color or
/// light and dark mode change, so it always matches the Dock. SwiftUI's `Image` doesn't.
struct AppIconImage: View {
    let size: CGFloat

    var body: some View {
        IconView().frame(width: size, height: size).accessibilityHidden(true)
    }

    private struct IconView: NSViewRepresentable {
        func makeNSView(context: Context) -> NSImageView {
            let view = NSImageView()
            view.image = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
            view.imageScaling = .scaleProportionallyUpOrDown
            for axis in [NSLayoutConstraint.Orientation.horizontal, .vertical] {
                view.setContentCompressionResistancePriority(.defaultLow, for: axis)
                view.setContentHuggingPriority(.defaultLow, for: axis)
            }
            return view
        }

        func updateNSView(_ view: NSImageView, context: Context) {}
    }
}

/// A small picture of the row to look for in System Settings, with its switch turning on.
struct PermissionDemo: View {
    let pageName: String
    let isGranted: Bool
    @State private var showsOn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isOn: Bool { isGranted || showsOn }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(pageName, systemImage: "hand.raised.fill")
                .font(.headline)
                .padding(.leading, 4)
            HStack(spacing: 12) {
                AppIconImage(size: 32)
                Text("CleanSlate")
                Spacer()
                switchShape
            }
            .padding(12)
            .background(.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.primary.opacity(0.1))
            }
        }
        .padding(16)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(width: 340)
        .accessibilityElement()
        .accessibilityLabel("\(pageName) for CleanSlate is \(isGranted ? "on" : "off")")
        .task {
            guard !reduceMotion else { return showsOn = true }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                withAnimation(.easeInOut(duration: 0.25)) { showsOn = true }
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                withAnimation(.easeInOut(duration: 0.25)) { showsOn = false }
            }
        }
    }

    private var switchShape: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary.opacity(0.15)))
            .frame(width: 38, height: 22)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle().fill(.white).padding(2).shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
            }
    }
}

/// Command and W being pressed and held while a three-second bar fills.
struct HoldDemo: View {
    @State private var isHeld = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 22) {
            HStack(spacing: 12) {
                keycap("⌘")
                keycap("W")
            }
            Capsule()
                .fill(.primary.opacity(0.1))
                .frame(width: 156, height: 5)
                .overlay(alignment: .leading) {
                    Capsule().fill(.tint).frame(width: isHeld ? 156 : 0, height: 5)
                        .animation(isHeld ? .linear(duration: 3) : .easeOut(duration: 0.2), value: isHeld)
                }
        }
        .accessibilityElement()
        .accessibilityLabel("Hold Command W for 3 seconds")
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                isHeld = true
                try? await Task.sleep(nanoseconds: 3_300_000_000)
                isHeld = false
            }
        }
    }

    private func keycap(_ symbol: String) -> some View {
        Text(symbol)
            .font(.system(size: 30, weight: .medium))
            .frame(width: 72, height: 72)
            .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.primary.opacity(0.15))
            }
            .shadow(color: .black.opacity(isHeld ? 0.05 : 0.15), radius: isHeld ? 1 : 3, y: isHeld ? 0 : 2)
            .offset(y: isHeld ? 2 : 0)
            .animation(.easeOut(duration: 0.12), value: isHeld)
    }
}
