import SwiftUI

/// A key drawn the way the overlay draws it: SF Mono on a hairline
/// outline, so Settings and the bar spell keys the same way.
struct Keycap: View {
    let key: String

    var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(.background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(.tertiary, lineWidth: 0.5)
            )
            .shadow(color: .primary.opacity(0.12), radius: 0, x: 0, y: 1)
    }
}

/// A row of "key – what it does" pairs under a shortcut.
struct KeyLegend: View {
    let entries: [(keys: [String], meaning: String)]

    var body: some View {
        HStack(spacing: 16) {
            ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                HStack(spacing: 6) {
                    HStack(spacing: 3) {
                        ForEach(entry.keys, id: \.self) { Keycap(key: $0) }
                    }
                    Text(entry.meaning)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            Spacer(minLength: 0)
        }
    }
}

/// Splits a formatted shortcut ("⇧⌘Space") into one keycap per key.
enum ShortcutKeycaps {
    static func keys(for formatted: String) -> [String] {
        let modifiers: Set<Character> = ["⌃", "⌥", "⇧", "⌘"]
        var keys: [String] = []
        var rest = Substring(formatted)
        while let first = rest.first, modifiers.contains(first) {
            keys.append(String(first))
            rest = rest.dropFirst()
        }
        if !rest.isEmpty { keys.append(String(rest)) }
        return keys
    }
}

/// Rounds a slider's value to `step` in the binding rather than passing
/// `step:` to `Slider`, which on macOS draws a tick mark per step.
private func snapped(_ value: Binding<Double>, step: Double) -> Binding<Double> {
    Binding(
        get: { value.wrappedValue },
        set: { value.wrappedValue = ($0 / step).rounded() * step }
    )
}

/// A labelled slider with its value read out at the end, the one shape
/// every numeric setting takes.
struct ValueSlider: View {
    enum Unit {
        case percent, points, pixels, seconds

        func format(_ value: Double) -> String {
            switch self {
            case .percent: return "\(Int((value * 100).rounded()))%"
            case .points: return "\(Int(value)) pt"
            // A true minus sign, so negative offsets line up with positive ones.
            case .pixels: return "\(Int(value))".replacingOccurrences(of: "-", with: "−") + " px"
            case .seconds:
                let whole = value.rounded() == value
                return (whole ? "\(Int(value))" : String(format: "%.1f", value)) + " s"
            }
        }
    }

    let title: String
    var caption: String?
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let unit: Unit

    var body: some View {
        LabeledContent {
            HStack(spacing: 10) {
                Slider(value: snapped($value, step: step), in: range)
                    .labelsHidden()
                    .accessibilityLabel(title)
                    .accessibilityValue(unit.format(value))
                Text(unit.format(value))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, alignment: .trailing)
            }
            .frame(width: 260)
        } label: {
            Text(title)
            if let caption { Text(caption) }
        }
    }
}

/// A Slow…Fast slider for speeds, where the number itself means nothing
/// to the user.
struct SpeedSlider: View {
    let title: String
    var caption: String?
    @Binding var value: Double

    var body: some View {
        LabeledContent {
            HStack(spacing: 8) {
                Text("Slow").font(.caption).foregroundStyle(.secondary)
                Slider(value: snapped($value, step: 1), in: 1...10)
                    .labelsHidden()
                    .accessibilityLabel(title)
                Text("Fast").font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 260)
        } label: {
            Text(title)
            if let caption { Text(caption) }
        }
    }
}

/// A short monospaced text field for keys the user types (alphabet,
/// scroll keys, triggers).
struct KeysField: View {
    let title: String
    let prompt: String
    @Binding var text: String
    var width: CGFloat = 100

    var body: some View {
        TextField(title, text: $text, prompt: Text(prompt))
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .font(.system(.body, design: .monospaced))
            .multilineTextAlignment(.center)
            .frame(width: width)
    }
}
