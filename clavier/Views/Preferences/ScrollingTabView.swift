import SwiftUI

struct ScrollingTabView: View {
    @AppStorage(AppSettings.Keys.scrollShortcutKeyCode) private var scrollShortcutKeyCode: Int = AppSettings.Defaults.scrollShortcutKeyCode
    @AppStorage(AppSettings.Keys.scrollShortcutModifiers) private var scrollShortcutModifiers: Int = AppSettings.Defaults.scrollShortcutModifiers
    @AppStorage(AppSettings.Keys.scrollArrowMode) private var scrollArrowMode: ScrollArrowMode = AppSettings.Defaults.scrollArrowMode
    @AppStorage(AppSettings.Keys.showScrollAreaNumbers) private var showScrollAreaNumbers: Bool = AppSettings.Defaults.showScrollAreaNumbers
    @AppStorage(AppSettings.Keys.scrollKeys) private var scrollKeys: String = AppSettings.Defaults.scrollKeys
    @AppStorage(AppSettings.Keys.scrollSpeed) private var scrollSpeed: Double = AppSettings.Defaults.scrollSpeed
    @AppStorage(AppSettings.Keys.dashSpeed) private var dashSpeed: Double = AppSettings.Defaults.dashSpeed
    @AppStorage(AppSettings.Keys.autoScrollDeactivation) private var autoScrollDeactivation: Bool = AppSettings.Defaults.autoScrollDeactivation
    @AppStorage(AppSettings.Keys.scrollDeactivationDelay) private var scrollDeactivationDelay: Double = AppSettings.Defaults.scrollDeactivationDelay

    var body: some View {
        Form {
            Section("Activation") {
                LabeledContent("Scroll shortcut") {
                    ShortcutRecorderView(keyCode: $scrollShortcutKeyCode, modifiers: $scrollShortcutModifiers)
                }
                KeyLegend(entries: [
                    (["esc"], "exit"),
                    (["⇧"], "hold to dash"),
                ])
            }

            Section("Controls") {
                Picker(selection: $scrollArrowMode) {
                    Text("Select").tag(ScrollArrowMode.select)
                    Text("Scroll").tag(ScrollArrowMode.scroll)
                } label: {
                    Text("Arrow keys")
                    Text("Select moves between areas; Scroll scrolls the selected one.")
                }
                .pickerStyle(.segmented)

                Toggle("Show area numbers", isOn: $showScrollAreaNumbers)

                LabeledContent {
                    KeysField(title: "Scroll keys", prompt: AppSettings.Defaults.scrollKeys, text: $scrollKeys, width: 80)
                        .onChange(of: scrollKeys) { _, newValue in
                            let cleaned = AppSettings.sanitizeScrollKeys(newValue)
                            if cleaned != newValue { scrollKeys = cleaned }
                        }
                } label: {
                    Text("Scroll keys")
                    Text("Left, down, up, right.")
                }
            }

            Section("Speed") {
                SpeedSlider(title: "Scroll speed", value: $scrollSpeed)
                SpeedSlider(title: "Dash speed", caption: "While holding ⇧.", value: $dashSpeed)
            }

            Section("Exit") {
                Toggle("Exit after inactivity", isOn: $autoScrollDeactivation)
                ValueSlider(title: "Exit after", value: $scrollDeactivationDelay, range: 1...30, step: 0.5, unit: .seconds)
                    .disabled(!autoScrollDeactivation)
            }
        }
        .formStyle(.grouped)
    }
}
