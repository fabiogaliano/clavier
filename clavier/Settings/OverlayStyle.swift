import AppKit

/// Appearance snapshot shared by the hint and scroll overlays.
///
/// Built once per session (or per Preferences render) through
/// `AppSettings.hintStyle` / `AppSettings.scrollStyle` and passed down to
/// the renderers, so no view factory reads `UserDefaults` itself.
struct OverlayStyle: Equatable {
    let fontSize: CGFloat
    /// The one colour the overlay owns: tag tint, match boxes, the selected
    /// scroll area, the bar's caret and countdown.
    let accentColor: NSColor
    /// Strength of the accent tint over the glass.
    let tintOpacity: CGFloat
    /// Strength of the specular highlight along the top edge.
    let edgeOpacity: CGFloat
    let horizontalOffset: CGFloat
    let showTail: Bool
    /// Draw tokens in capitals; matching is case-insensitive either way.
    let uppercase: Bool
    let paddingX: CGFloat
    let paddingY: CGFloat

    /// Letters on the tint follow the accent's lightness, so a pale accent
    /// can never leave white letters unreadable.
    var textColor: NSColor { DesignSystem.Ink.onAccent(accentColor) }

    /// Letters not yet typed recede so the typed prefix carries the eye.
    var remainderTextColor: NSColor {
        textColor.withAlphaComponent(textColor.alphaComponent * 0.55)
    }

    /// Reads a raw stored value for a settings key; `nil` means "not stored".
    typealias Lookup = (String) -> Any?

    static func parseHint(_ value: @escaping Lookup, accentColor: NSColor = .controlAccentColor) -> OverlayStyle {
        typealias K = AppSettings.Keys
        typealias D = AppSettings.Defaults
        let reader = Reader(value: value)
        return OverlayStyle(
            fontSize: reader.positive(K.hintSize, D.hintSize),
            accentColor: reader.accent(systemAccent: accentColor),
            tintOpacity: reader.opacity(K.hintBackgroundOpacity, D.hintBackgroundOpacity),
            edgeOpacity: reader.opacity(K.hintBorderOpacity, D.hintBorderOpacity),
            horizontalOffset: reader.double(K.hintHorizontalOffset, D.hintHorizontalOffset),
            showTail: reader.bool(K.showHintTail, D.showHintTail),
            uppercase: reader.bool(K.hintUppercase, D.hintUppercase),
            paddingX: reader.nonNegative(K.hintPaddingX, D.hintPaddingX),
            paddingY: reader.nonNegative(K.hintPaddingY, D.hintPaddingY)
        )
    }

    /// Scroll numbers are siblings of hint tags: same accent, tint and edge,
    /// their own size, and fixed geometry (no typed prefix, tail or offset).
    static func parseScroll(_ value: @escaping Lookup, accentColor: NSColor = .controlAccentColor) -> OverlayStyle {
        typealias K = AppSettings.Keys
        typealias D = AppSettings.Defaults
        let reader = Reader(value: value)
        return OverlayStyle(
            fontSize: reader.positive(K.scrollHintSize, D.scrollHintSize),
            accentColor: reader.accent(systemAccent: accentColor),
            tintOpacity: reader.opacity(K.hintBackgroundOpacity, D.hintBackgroundOpacity),
            edgeOpacity: reader.opacity(K.hintBorderOpacity, D.hintBorderOpacity),
            horizontalOffset: 0,
            showTail: false,
            uppercase: false,
            paddingX: 6,
            paddingY: 3
        )
    }

    /// Distinguishes "not stored" from a stored zero — a user-chosen 0 %
    /// opacity must stay 0 % rather than being mistaken for "unset".
    private struct Reader {
        let value: Lookup

        func double(_ key: String, _ fallback: Double) -> CGFloat {
            guard let number = value(key) as? NSNumber, number.doubleValue.isFinite else {
                return CGFloat(fallback)
            }
            return CGFloat(number.doubleValue)
        }

        func opacity(_ key: String, _ fallback: Double) -> CGFloat {
            min(max(double(key, fallback), 0), 1)
        }

        func positive(_ key: String, _ fallback: Double) -> CGFloat {
            let d = double(key, fallback)
            return d > 0 ? d : CGFloat(fallback)
        }

        func nonNegative(_ key: String, _ fallback: Double) -> CGFloat {
            max(double(key, fallback), 0)
        }

        func bool(_ key: String, _ fallback: Bool) -> Bool {
            (value(key) as? NSNumber)?.boolValue ?? fallback
        }

        func accent(systemAccent: NSColor) -> NSColor {
            typealias K = AppSettings.Keys
            typealias D = AppSettings.Defaults
            return bool(K.useSystemAccentColor, D.useSystemAccentColor)
                ? systemAccent
                : color(K.hintBackgroundHex, D.hintBackgroundHex)
        }

        func color(_ key: String, _ fallbackHex: String) -> NSColor {
            if let raw = value(key) as? String, let color = NSColor(validatingHex: raw) {
                return color
            }
            return NSColor(hex: fallbackHex)
        }
    }
}

extension AppSettings {
    static var hintStyle: OverlayStyle {
        OverlayStyle.parseHint { UserDefaults.standard.object(forKey: $0) }
    }

    static var scrollStyle: OverlayStyle {
        OverlayStyle.parseScroll { UserDefaults.standard.object(forKey: $0) }
    }
}
