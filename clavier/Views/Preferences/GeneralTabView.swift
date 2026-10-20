import SwiftUI
import Carbon

struct GeneralTabView: View {
    @AppStorage(AppSettings.Keys.chromiumAccessibilityWakeEnabled)
    private var chromiumWakeEnabled: Bool = AppSettings.Defaults.chromiumAccessibilityWakeEnabled

    @AppStorage(AppSettings.Keys.spotifyAccessibilityHelpEnabled)
    private var spotifyHelpEnabled: Bool = AppSettings.Defaults.spotifyAccessibilityHelpEnabled

    @AppStorage(AppSettings.Keys.spotifyAutoRelaunchEnabled)
    private var spotifyAutoRelaunch: Bool = AppSettings.Defaults.spotifyAutoRelaunchEnabled

    @State private var accessibilityGranted: Bool = AXIsProcessTrusted()

    private let permissionTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section("Permissions") {
                if accessibilityGranted {
                    LabeledContent {
                        Button("Try hints on this window") {
                            Task { @MainActor in
                                // Let this click's mouse-up land before the
                                // overlay and event tap take over.
                                try? await Task.sleep(for: .milliseconds(150))
                                HintModeController.shared?.toggleHintMode()
                            }
                        }
                    } label: {
                        Label {
                            Text("Accessibility access granted")
                        } icon: {
                            Image(glyph: .check).foregroundStyle(.tint)
                        }
                    }
                } else {
                    LabeledContent {
                        Button("Open Accessibility Settings…") {
                            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
                            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
                        }
                    } label: {
                        Text("Accessibility access not granted")
                            .foregroundStyle(Color(nsColor: DesignSystem.Ink.alert))
                        Text("clavier needs it to read and click other apps' controls.")
                    }
                }
            }
            .onReceive(permissionTimer) { _ in
                accessibilityGranted = AXIsProcessTrusted()
            }

            Section("Chromium apps") {
                Toggle(isOn: $chromiumWakeEnabled) {
                    Text("Wake accessibility in Chromium apps")
                    Text("Lets hints work in Chromium browsers and Electron apps such as Slack and Notion. They use a little more memory while it's on.")
                }
            }

            Section("Spotify") {
                Toggle("Show help when hints don't work", isOn: $spotifyHelpEnabled)
                Toggle(isOn: $spotifyAutoRelaunch) {
                    Text("Relaunch Spotify with accessibility on")
                    Text("Adds about 2 seconds to each Spotify launch.")
                }
                HStack {
                    Spacer()
                    Button("Show Spotify help…") {
                        SpotifyAccessibilityHelper.shared.presentManually()
                    }
                }
            }

            Section {
                HStack(spacing: 12) {
                    Image(glyph: .mark, size: 32)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("clavier")
                            .font(.system(.headline, design: .monospaced))
                        Text("Navigate any Mac app without the mouse.")
                            .foregroundStyle(.secondary)
                        Text(versionString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .formStyle(.grouped)
    }

    private var versionString: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        guard let build = info?["CFBundleVersion"] as? String else { return "Version \(version)" }
        return "Version \(version) (\(build))"
    }
}
