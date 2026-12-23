import SwiftUI

/// The first-launch walkthrough. Its permission page also helps when macOS takes the permission away later.
struct SetupView: View {
    enum Page: Int, CaseIterable { case welcome, permission, timeLimit, ready }

    @ObservedObject var model: AppModel
    @State var page: Page
    /// Only the permission page, for someone who finished setup before.
    var isRepair = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch page {
                case .welcome: WelcomePage { go(to: .permission) }
                case .permission: PermissionPage(model: model, isRepair: isRepair) {
                    isRepair ? model.startCleaning() : go(to: .timeLimit)
                }
                case .timeLimit: TimeLimitPage(model: model) { go(to: .ready) }
                case .ready: ReadyPage(model: model)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .opacity.combined(with: .offset(x: 24)), removal: .opacity))

            PageDots(count: Page.allCases.count, current: page.rawValue).opacity(isRepair ? 0 : 1)
        }
        .padding(.horizontal, 48)
        .padding(.top, 48)
        .padding(.bottom, 24)
        .frame(width: 500, height: 580)
        .ignoresSafeArea()
        .tint(.cleanSlate)
    }

    private func go(to next: Page) {
        withAnimation(.easeOut(duration: 0.3)) { page = next }
    }
}

extension Color {
    /// The blue of the cloth in the app icon.
    static let cleanSlate = Color(red: 0.16, green: 0.49, blue: 0.88)
}

private struct WelcomePage: View {
    let next: () -> Void

    var body: some View {
        PageLayout(
            title: "CleanSlate",
            message: "Clean your Mac without accidentally pressing anything.",
            button: "Continue", action: next
        ) {
            AppIconImage(size: 176)
        } details: {
            Text("Your screen turns black, and the keyboard, trackpad and mouse are ignored while you wipe them down. Everything comes back when you’re done.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

private struct PermissionPage: View {
    @ObservedObject var model: AppModel
    let isRepair: Bool
    let next: () -> Void
    @State private var requests = 0
    @State private var secondsWaiting = 0

    private var missing: Permission? { model.missingPermission }

    var body: some View {
        PageLayout(
            title: missing == nil ? "You’re all set" : isRepair ? "Permission needed again" : "Turn on one switch",
            message: missing == nil
                ? "CleanSlate can now ignore key presses and clicks."
                : isRepair
                    ? "It was turned off, or this is a different copy of CleanSlate."
                    : "macOS asks you to approve any app that blocks input.",
            button: missing != nil ? "Open System Settings" : isRepair ? "Start Cleaning" : "Continue",
            action: missing == nil ? next : request
        ) {
            PermissionDemo(pageName: (missing ?? .accessibility).pageName, isGranted: missing == nil)
        } details: {
            VStack(alignment: .leading, spacing: 12) {
                if let missing {
                    Row(symbol: "1.circle.fill", "Click **Open System Settings**, and again if asked.")
                    Row(symbol: "2.circle.fill", "Under **\(missing.pageName)**, turn on **CleanSlate**.")
                    if missing == .accessibility && Permission.usesProtectionOverride {
                        Row(symbol: "3.circle.fill", "Choose **Override System Protections**, not Choose Apps, and click each OK. Every app of this kind gets that warning.")
                    } else if missing == .inputMonitoring {
                        Row(symbol: "3.circle.fill", "If macOS offers **Quit & Reopen**, click it.")
                    } else {
                        Row(symbol: "3.circle.fill", "Come back here. This page updates by itself.")
                    }
                    if Permission.mayHaveOldEntry(
                        setupComplete: model.preferences.setupComplete, requests: requests, secondsWaiting: secondsWaiting) {
                        Row(symbol: "arrow.counterclockwise", "**Already on?** That’s an older copy. Remove it with the minus button, then add CleanSlate with the plus button.")
                    }
                }
                Row(symbol: "lock.fill", "Key presses stay on this Mac. They are never recorded or sent anywhere.")
                    .foregroundStyle(.secondary)
            }
        }
        // macOS sends no notification for this, so look once a second, only while this page is waiting.
        .task(id: missing) {
            while missing != nil, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                secondsWaiting += 1
                model.refreshPermission()
                if model.missingPermission == nil { return NSApp.activate(ignoringOtherApps: true) }
            }
        }
    }

    private func request() {
        requests += 1
        missing?.request()
    }
}

private struct TimeLimitPage: View {
    @ObservedObject var model: AppModel
    let next: () -> Void

    var body: some View {
        PageLayout(
            title: "Turn off by itself?",
            message: "Your Mac comes back even if you forget the shortcut.",
            button: "Continue", action: next
        ) {
            TimeLimitDial(minutes: model.timeLimit)
        } details: {
            VStack(spacing: 14) {
                HStack {
                    Toggle("Turn off automatically after", isOn: $model.hasTimeLimit).toggleStyle(.switch).controlSize(.small)
                    MinutesField(model: model)
                }
                Text(model.hasTimeLimit
                    ? "Anything from 1 to 60 minutes. You can change this later."
                    : "Cleaning goes on until you hold Command-W, or press Command-Option-Escape or the power button.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(height: 36, alignment: .top)
            }
        }
    }
}

private struct ReadyPage: View {
    @ObservedObject var model: AppModel

    var body: some View {
        PageLayout(
            title: "Ready when you are",
            message: "Opening CleanSlate starts cleaning right away.",
            button: "Start Cleaning", action: model.finishSetupAndStart
        ) {
            HoldDemo()
        } details: {
            VStack(alignment: .leading, spacing: 12) {
                Row(symbol: "command", "Hold **Command-W** for 3 seconds to exit.")
                Row(symbol: "gearshape", "Hold **Shift-Command-W** instead to open settings.")
                if let minutes = model.timeLimit {
                    Row(symbol: "timer", "CleanSlate turns itself off after \(Preferences.describe(minutes: minutes)).")
                }
                if TouchBarHardware.isPresent {
                    Row(symbol: "rectangle.righthalf.inset.filled", "The Touch Bar goes black, except for macOS’s own controls on the right.")
                }
            }
        }
    }
}

/// Every page shares one shape: picture, title, message, details, one button.
private struct PageLayout<Hero: View, Details: View>: View {
    let title: String
    let message: String
    let button: String
    let action: () -> Void
    @ViewBuilder let hero: Hero
    @ViewBuilder let details: Details

    var body: some View {
        VStack(spacing: 0) {
            hero.frame(height: 176)
            Text(title)
                .font(.system(size: 28, weight: .bold))
                .padding(.top, 20)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
            Spacer(minLength: 12)
            details.fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 16)
            Button(action: action) { Text(button).frame(minWidth: 180) }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .padding(.bottom, 20)
        }
    }
}

/// An icon and a sentence, with every icon in the same column.
private struct Row: View {
    let symbol: String
    let text: LocalizedStringKey

    init(symbol: String, _ text: LocalizedStringKey) {
        self.symbol = symbol
        self.text = text
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(.tint)
                .frame(width: 20)
                .accessibilityHidden(true)
            Text(text)
        }
    }
}

private struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill(index == current ? Color.primary.opacity(0.7) : Color.primary.opacity(0.18))
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}
