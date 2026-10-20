import SwiftUI

struct AppearanceTabView: View {
    @AppStorage(AppSettings.Keys.hintBackgroundHex) private var accentHex: String = AppSettings.Defaults.hintBackgroundHex
    @AppStorage(AppSettings.Keys.useSystemAccentColor) private var useSystemAccent: Bool = AppSettings.Defaults.useSystemAccentColor
    @AppStorage(AppSettings.Keys.hintBackgroundOpacity) private var tintOpacity: Double = AppSettings.Defaults.hintBackgroundOpacity
    @AppStorage(AppSettings.Keys.hintBorderOpacity) private var edgeOpacity: Double = AppSettings.Defaults.hintBorderOpacity
    @AppStorage(AppSettings.Keys.hintSize) private var hintSize: Double = AppSettings.Defaults.hintSize
    @AppStorage(AppSettings.Keys.hintHorizontalOffset) private var hintHorizontalOffset: Double = AppSettings.Defaults.hintHorizontalOffset
    @AppStorage(AppSettings.Keys.showHintTail) private var showHintTail: Bool = AppSettings.Defaults.showHintTail
    @AppStorage(AppSettings.Keys.hintUppercase) private var hintUppercase: Bool = AppSettings.Defaults.hintUppercase
    @AppStorage(AppSettings.Keys.hintPaddingX) private var hintPaddingX: Double = AppSettings.Defaults.hintPaddingX
    @AppStorage(AppSettings.Keys.hintPaddingY) private var hintPaddingY: Double = AppSettings.Defaults.hintPaddingY
    @AppStorage(AppSettings.Keys.scrollHintSize) private var scrollHintSize: Double = AppSettings.Defaults.scrollHintSize

    @State private var confirmingReset = false

    var body: some View {
        Form {
            Section {
                // Every @AppStorage change above invalidates this body, so the
                // styles are re-parsed from UserDefaults exactly as the
                // overlays will parse them at activation.
                OverlayPreviewView(
                    hintStyle: AppSettings.hintStyle,
                    scrollStyle: AppSettings.scrollStyle,
                    token: String(AppSettings.hintCharacters.characters.prefix(2))
                )
                .listRowInsets(EdgeInsets())
            }

            Section("Colour") {
                LabeledContent {
                    HStack(spacing: 10) {
                        Picker("Accent source", selection: $useSystemAccent) {
                            Text("System").tag(true)
                            Text("Custom").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                        ColorPicker("Custom accent", selection: Binding(
                            get: { Color(hex: accentHex) },
                            set: { accentHex = $0.toHex() }
                        ), supportsOpacity: false)
                        .labelsHidden()
                        .disabled(useSystemAccent)
                    }
                } label: {
                    Text("Accent")
                    Text("Hints, search matches, the selected scroll area and the caret.")
                }
                ValueSlider(title: "Tint", value: $tintOpacity, range: 0...1, step: 0.05, unit: .percent)
                ValueSlider(title: "Edge highlight", value: $edgeOpacity, range: 0...1, step: 0.05, unit: .percent)
            }

            Section("Hint tags") {
                ValueSlider(title: "Size", value: $hintSize, range: 10...20, step: 1, unit: .points)
                Toggle("Capital letters", isOn: $hintUppercase)
                Toggle("Point to the element", isOn: $showHintTail)
                ValueSlider(title: "Padding across", value: $hintPaddingX, range: 0...10, step: 1, unit: .pixels)
                ValueSlider(title: "Padding down", value: $hintPaddingY, range: 0...8, step: 1, unit: .pixels)
                ValueSlider(
                    title: "Offset",
                    caption: "Negative moves tags left, over icons.",
                    value: $hintHorizontalOffset,
                    range: -200...200,
                    step: 5,
                    unit: .pixels
                )
            }

            Section("Scroll numbers") {
                ValueSlider(title: "Size", value: $scrollHintSize, range: 10...22, step: 1, unit: .points)
            }

            HStack {
                Spacer()
                Button("Reset appearance…") { confirmingReset = true }
            }
            .listRowBackground(Color.clear)
        }
        .formStyle(.grouped)
        .confirmationDialog("Reset appearance to the defaults?", isPresented: $confirmingReset) {
            Button("Reset", role: .destructive, action: resetToDefaults)
        }
    }

    private func resetToDefaults() {
        typealias D = AppSettings.Defaults
        accentHex = D.hintBackgroundHex
        useSystemAccent = D.useSystemAccentColor
        tintOpacity = D.hintBackgroundOpacity
        edgeOpacity = D.hintBorderOpacity
        hintSize = D.hintSize
        hintHorizontalOffset = D.hintHorizontalOffset
        showHintTail = D.showHintTail
        hintUppercase = D.hintUppercase
        hintPaddingX = D.hintPaddingX
        hintPaddingY = D.hintPaddingY
        scrollHintSize = D.scrollHintSize
    }
}
