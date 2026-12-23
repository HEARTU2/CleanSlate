import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    Toggle(isOn: $model.hasTimeLimit) {
                        Text("Turn off automatically")
                        Text(model.hasTimeLimit ? "In case you can’t use the shortcut." : "Cleaning goes on until you end it.")
                    }
                    LabeledContent("After") { MinutesField(model: model) }
                }
                Section("While cleaning, hold for 3 seconds") {
                    LabeledContent("Exit", value: "⌘W")
                    LabeledContent("Open settings", value: "⇧⌘W")
                }
                Section {
                    LabeledContent("Permission to block input") {
                        if model.missingPermission == nil {
                            Text("On")
                        } else {
                            Button("Turn On…") { model.showPermissionHelp() }
                        }
                    }
                    if TouchBarHardware.isPresent {
                        LabeledContent {
                            Button("Keyboard Settings…") { SystemSettings.openKeyboard() }
                        } label: {
                            Text("Touch Bar")
                            Text("macOS keeps its Control Strip visible. To black out the whole bar, turn off Show Control Strip in Touch Bar Settings.")
                        }
                    }
                }
                Section {
                    LabeledContent("Version", value: Bundle.main.version)
                    LabeledContent("License") {
                        Button("GNU GPL v3") { NSApp.orderFrontStandardAboutPanel(nil) }.buttonStyle(.link)
                    }
                    if let repository = Bundle.main.repositoryURL {
                        LabeledContent("Source code") { Link("GitHub", destination: repository) }
                    }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)

            HStack {
                Button("Replay Setup") { model.showSetup() }
                Spacer()
                Button("Start Cleaning") { model.startCleaning() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(20)
        }
        .frame(width: 480)
        .tint(.cleanSlate)
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension Bundle {
    var version: String { object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    /// Set `CleanSlateRepositoryURL` in Info.plist once the repository exists. Empty hides the link.
    var repositoryURL: URL? {
        guard let address = object(forInfoDictionaryKey: "CleanSlateRepositoryURL") as? String, !address.isEmpty else { return nil }
        return URL(string: address)
    }
}
