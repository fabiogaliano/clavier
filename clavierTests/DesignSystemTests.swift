import XCTest
import AppKit
@testable import clavier

final class DesignSystemTests: XCTestCase {

    func test_shortcutKeycaps_splitModifiersFromKey() {
        XCTAssertEqual(ShortcutKeycaps.keys(for: "⇧⌘Space"), ["⇧", "⌘", "Space"])
        XCTAssertEqual(ShortcutKeycaps.keys(for: "F17"), ["F17"])
        XCTAssertEqual(ShortcutKeycaps.keys(for: "⌃⌥J"), ["⌃", "⌥", "J"])
    }

    func test_valueFormats_useUnitsAndATrueMinus() {
        XCTAssertEqual(ValueSlider.Unit.percent.format(0.72), "72%")
        XCTAssertEqual(ValueSlider.Unit.points.format(12), "12 pt")
        XCTAssertEqual(ValueSlider.Unit.pixels.format(-25), "−25 px")
        XCTAssertEqual(ValueSlider.Unit.seconds.format(10), "10 s")
        XCTAssertEqual(ValueSlider.Unit.seconds.format(7.5), "7.5 s")
    }

    @MainActor
    func test_everyGlyph_rendersAsATemplateAtItsSize() {
        for glyph in DesignSystem.Glyph.allCases {
            let image = glyph.image(size: 20)
            XCTAssertTrue(image.isTemplate, "\(glyph)")
            XCTAssertEqual(image.size, NSSize(width: 20, height: 20))
        }
    }
}
