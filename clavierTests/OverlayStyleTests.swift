import XCTest
import AppKit
@testable import clavier

final class OverlayStyleTests: XCTestCase {

    private typealias K = AppSettings.Keys
    private typealias D = AppSettings.Defaults

    private func hint(_ stored: [String: Any]) -> OverlayStyle {
        OverlayStyle.parseHint({ stored[$0] }, accentColor: .systemPink)
    }

    private func scroll(_ stored: [String: Any]) -> OverlayStyle {
        OverlayStyle.parseScroll({ stored[$0] }, accentColor: .systemPink)
    }

    // MARK: - Letter case

    func test_hint_uppercase_defaultsOff_andReadsStoredValue() {
        XCTAssertFalse(hint([:]).uppercase)
        XCTAssertTrue(hint([K.hintUppercase: true]).uppercase)
    }

    @MainActor
    func test_attributedToken_followsCaseSetting() {
        let lower = HintLabelRenderer.attributedToken("as", typedPrefix: "a", style: hint([:]))
        let upper = HintLabelRenderer.attributedToken("as", typedPrefix: "a", style: hint([K.hintUppercase: true]))
        XCTAssertEqual(lower.string, "as")
        XCTAssertEqual(upper.string, "AS")
    }

    // MARK: - Opacity

    func test_hint_zeroOpacity_staysZero() {
        let style = hint([K.hintBackgroundOpacity: 0.0, K.hintBorderOpacity: 0.0])
        XCTAssertEqual(style.tintOpacity, 0)
        XCTAssertEqual(style.edgeOpacity, 0)
    }

    func test_hint_unsetOpacity_usesDefaults() {
        let style = hint([:])
        XCTAssertEqual(style.tintOpacity, CGFloat(D.hintBackgroundOpacity))
        XCTAssertEqual(style.edgeOpacity, CGFloat(D.hintBorderOpacity))
    }

    func test_opacity_isClampedToUnitRange() {
        let style = hint([K.hintBackgroundOpacity: 1.7, K.hintBorderOpacity: -0.2])
        XCTAssertEqual(style.tintOpacity, 1)
        XCTAssertEqual(style.edgeOpacity, 0)
    }

    func test_opacity_storedAsNSNumber_isRead() {
        let style = hint([K.hintBackgroundOpacity: NSNumber(value: 0.45)])
        XCTAssertEqual(style.tintOpacity, 0.45, accuracy: 0.0001)
    }

    // MARK: - Sizes and padding

    func test_nonPositiveFontSize_fallsBackToDefault() {
        XCTAssertEqual(hint([K.hintSize: 0.0]).fontSize, CGFloat(D.hintSize))
        XCTAssertEqual(scroll([K.scrollHintSize: -3.0]).fontSize, CGFloat(D.scrollHintSize))
        XCTAssertEqual(hint([K.hintSize: 16.0]).fontSize, 16)
    }

    func test_zeroPadding_isKept() {
        let style = hint([K.hintPaddingX: 0.0, K.hintPaddingY: 0.0])
        XCTAssertEqual(style.paddingX, 0)
        XCTAssertEqual(style.paddingY, 0)
    }

    func test_horizontalOffset_keepsNegativeValues() {
        XCTAssertEqual(hint([K.hintHorizontalOffset: -25.0]).horizontalOffset, -25)
    }

    // MARK: - Accent

    func test_customAccent_isParsed() {
        XCTAssertEqual(hint([K.hintBackgroundHex: "#FF0000"]).accentColor, NSColor(hex: "#FF0000"))
    }

    func test_invalidHex_fallsBackToDefaultAccent() {
        XCTAssertEqual(hint([K.hintBackgroundHex: "#12"]).accentColor, NSColor(hex: D.hintBackgroundHex))
    }

    func test_systemAccent_overridesCustomAccent_forHintsAndScroll() {
        let stored: [String: Any] = [K.useSystemAccentColor: true, K.hintBackgroundHex: "#FF0000"]
        XCTAssertEqual(hint(stored).accentColor, .systemPink)
        XCTAssertEqual(scroll(stored).accentColor, .systemPink)
    }

    func test_scroll_sharesHintAccentTintAndEdge() {
        let stored: [String: Any] = [
            K.hintBackgroundHex: "#00FF00",
            K.hintBackgroundOpacity: 0.3,
            K.hintBorderOpacity: 0.9,
        ]
        let style = scroll(stored)
        XCTAssertEqual(style.accentColor, NSColor(hex: "#00FF00"))
        XCTAssertEqual(style.tintOpacity, 0.3, accuracy: 0.0001)
        XCTAssertEqual(style.edgeOpacity, 0.9, accuracy: 0.0001)
    }

    // MARK: - Text colour

    func test_text_isWhiteOnTheDefaultAccent() {
        XCTAssertEqual(hint([:]).textColor, .white)
    }

    func test_text_turnsDarkOnAPaleAccent() {
        let text = hint([K.hintBackgroundHex: "#FFE066"]).textColor.usingColorSpace(.sRGB)!
        XCTAssertLessThan(text.redComponent, 0.1)
    }

    func test_remainder_isTextColourAt55PercentAlpha() {
        let remainder = hint([:]).remainderTextColor.usingColorSpace(.sRGB)!
        XCTAssertEqual(remainder.redComponent, 1, accuracy: 0.001)
        XCTAssertEqual(remainder.alphaComponent, 0.55, accuracy: 0.001)
    }

    // MARK: - Shape

    func test_radius_isAShareOfHeight_cappedForTallBoxes() {
        XCTAssertEqual(DesignSystem.Radius.forHeight(20), 6, accuracy: 0.001)
        XCTAssertEqual(DesignSystem.Radius.forHeight(200), DesignSystem.Radius.cap)
    }

    // MARK: - Scroll specifics

    func test_scroll_usesFixedLabelGeometry() {
        let style = scroll([K.showHintTail: true, K.hintPaddingX: 1.0, K.hintHorizontalOffset: 40.0])
        XCTAssertFalse(style.showTail)
        XCTAssertEqual(style.paddingX, 6)
        XCTAssertEqual(style.paddingY, 3)
        XCTAssertEqual(style.horizontalOffset, 0)
    }

    // MARK: - Equatable

    func test_equalInputs_produceEqualStyles() {
        XCTAssertEqual(hint([K.hintSize: 14.0]), hint([K.hintSize: 14.0]))
        XCTAssertNotEqual(hint([K.hintSize: 14.0]), hint([K.hintSize: 15.0]))
    }
}
