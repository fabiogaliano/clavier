import SwiftUI

struct HintsTabView: View {
    @AppStorage(AppSettings.Keys.hintShortcutKeyCode) private var hintShortcutKeyCode: Int = AppSettings.Defaults.hintShortcutKeyCode
    @AppStorage(AppSettings.Keys.hintShortcutModifiers) private var hintShortcutModifiers: Int = AppSettings.Defaults.hintShortcutModifiers
    @AppStorage(AppSettings.Keys.hintCharacters) private var hintCharacters: String = AppSettings.Defaults.hintCharacters
    @AppStorage(AppSettings.Keys.textSearchEnabled) private var textSearchEnabled: Bool = AppSettings.Defaults.textSearchEnabled
    @AppStorage(AppSettings.Keys.searchBarAlwaysVisible) private var searchBarAlwaysVisible: Bool = AppSettings.Defaults.searchBarAlwaysVisible
    @AppStorage(AppSettings.Keys.minSearchCharacters) private var minSearchCharacters: Int = AppSettings.Defaults.minSearchCharacters
    @AppStorage(AppSettings.Keys.manualRefreshTrigger) private var manualRefreshTrigger: String = AppSettings.Defaults.manualRefreshTrigger
    @AppStorage(AppSettings.Keys.hideHintsPrefix) private var hideHintsPrefix: String = AppSettings.Defaults.hideHintsPrefix
    @AppStorage(AppSettings.Keys.continuousClickMode) private var continuousClickMode: Bool = AppSettings.Defaults.continuousClickMode
    @AppStorage(AppSettings.Keys.autoHintDeactivation) private var autoHintDeactivation: Bool = AppSettings.Defaults.autoHintDeactivation
    @AppStorage(AppSettings.Keys.hintDeactivationDelay) private var hintDeactivationDelay: Double = AppSettings.Defaults.hintDeactivationDelay
    @AppStorage(AppSettings.Keys.hintSystemChrome) private var hintSystemChrome: Bool = AppSettings.Defaults.hintSystemChrome

    var body: some View {
        Form {
            Section("Activation") {
                LabeledContent {
                    ShortcutRecorderView(keyCode: $hintShortcutKeyCode, modifiers: $hintShortcutModifiers)
                } label: {
                    Text("Hint shortcut")
                    Text("Press it again during a session to stay in continuous mode.")
                }
                Toggle("Hint the menu bar, status items and Dock", isOn: $hintSystemChrome)
                KeyLegend(entries: [
                    (["esc"], "clear search, then exit"),
                    (["⌥"], "clear search"),
                ])
            }

            Section("Hint letters") {
                LabeledContent {
                    KeysField(title: "Alphabet", prompt: AppSettings.Defaults.hintCharacters, text: $hintCharacters, width: 120)
                        .onChange(of: hintCharacters) { _, newValue in
                            let cleaned = AppSettings.sanitizeHintCharacters(newValue)
                            if cleaned != newValue { hintCharacters = cleaned }
                        }
                } label: {
                    Text("Alphabet")
                    Text("\(hintCharacters.count) letters make \(hintCharacters.count * hintCharacters.count) two-letter hints.")
                }
            }

            Section("Continuous mode") {
                Toggle("Start every session continuous", isOn: $continuousClickMode)
                Toggle("Exit after inactivity", isOn: $autoHintDeactivation)
                ValueSlider(title: "Exit after", value: $hintDeactivationDelay, range: 5...30, step: 0.5, unit: .seconds)
                    .disabled(!autoHintDeactivation)
            }

            Section("Search") {
                Toggle(isOn: $textSearchEnabled) {
                    Text("Search by text")
                    Text("Type an element's text to click it without its hint.")
                }

                if textSearchEnabled {
                    LabeledContent {
                        Stepper(value: $minSearchCharacters, in: AppSettings.Defaults.minSearchCharactersRange) {
                            Text("\(minSearchCharacters)").monospacedDigit()
                        }
                        .accessibilityLabel("Minimum characters")
                    } label: {
                        Text("Minimum characters")
                        Text("Clicks automatically when one match remains.")
                    }
                }

                Picker(selection: $searchBarAlwaysVisible) {
                    Text("Always").tag(true)
                    Text("Only when searching").tag(false)
                } label: {
                    Text("Show search bar")
                    Text("Status messages and the continuous countdown show either way.")
                }
            }

            Section {
                DisclosureGroup("Advanced") {
                    LabeledContent {
                        KeysField(title: "Refresh trigger", prompt: AppSettings.Defaults.manualRefreshTrigger, text: $manualRefreshTrigger, width: 60)
                            .onChange(of: manualRefreshTrigger) { _, newValue in
                                let cleaned = AppSettings.sanitizeManualRefreshTrigger(newValue)
                                if cleaned != newValue { manualRefreshTrigger = cleaned }
                            }
                    } label: {
                        Text("Refresh trigger")
                        Text("Type this to re-scan the window when hints are stale.")
                    }

                    LabeledContent {
                        KeysField(title: "Hide tags prefix", prompt: AppSettings.Defaults.hideHintsPrefix, text: $hideHintsPrefix, width: 60)
                            .onChange(of: hideHintsPrefix) { _, newValue in
                                let cleaned = AppSettings.sanitizeHideHintsPrefix(newValue)
                                if cleaned != newValue { hideHintsPrefix = cleaned }
                            }
                    } label: {
                        Text("Hide tags prefix")
                        Text("Type this first to hide tags and search only. Leave blank to turn it off.")
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
