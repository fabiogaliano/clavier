import AppKit
import SwiftUI

/// The building blocks every clavier surface is drawn from: type, ink,
/// corner radius and the hairline glyph family.
///
/// Overlay chrome (bar, tags, scroll numbers, keycaps) speaks SF Mono; the
/// Settings window and menu stay native SF Pro and borrow mono only where
/// they show something the user types. Colour is the user's accent plus one
/// alert, so nothing here invents a hue of its own.
enum DesignSystem {

    // MARK: - Type

    enum Typeface {
        /// Bar text: query, placeholder and status messages share one size
        /// and weight so the bar reads as a single line, not a stack of
        /// differently styled parts.
        static let barSize: CGFloat = 15
        /// Trailing info (count, countdown, "Why?") and keycap legends.
        static let barTrailingSize: CGFloat = 13

        static func bar(_ size: CGFloat = barSize) -> NSFont {
            .monospacedSystemFont(ofSize: size, weight: .regular)
        }

        /// Hint tags and scroll numbers. Medium rather than semibold: the
        /// glass tint already carries the tag, the letters only need to be
        /// legible on it.
        static func tag(_ size: CGFloat) -> NSFont {
            .monospacedSystemFont(ofSize: size, weight: .medium)
        }

        static func keycap(_ size: CGFloat = 11) -> NSFont {
            .monospacedSystemFont(ofSize: size, weight: .medium)
        }
    }

    // MARK: - Ink

    enum Ink {
        static var primary: NSColor { .labelColor }
        static var secondary: NSColor { .secondaryLabelColor }
        static var tertiary: NSColor { .tertiaryLabelColor }
        static var hairline: NSColor { NSColor.labelColor.withAlphaComponent(0.12) }
        /// The only colour besides the accent, and only ever next to words.
        static var alert: NSColor { .systemRed }

        /// Tag letters sit on the accent tint, so their colour follows the
        /// accent's lightness instead of being a separate setting.
        static func onAccent(_ accent: NSColor) -> NSColor {
            relativeLuminance(accent) > 0.5 ? NSColor.black.withAlphaComponent(0.85) : .white
        }

        static func relativeLuminance(_ color: NSColor) -> CGFloat {
            guard let c = color.usingColorSpace(.sRGB) else { return 0 }
            func linear(_ v: CGFloat) -> CGFloat {
                v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
        }
    }

    // MARK: - Shape

    enum Radius {
        /// One curve for every rounded rectangle the overlay draws (tags,
        /// scroll numbers, match boxes, click ring): the radius is a fixed
        /// share of the height, capped so tall boxes stay rectangles rather
        /// than turning into pills.
        static func forHeight(_ height: CGFloat) -> CGFloat {
            min(height * 0.3, cap)
        }

        static let cap: CGFloat = 8
    }

    /// Outline weight for match boxes, the selected scroll area and the
    /// click ring: heavier than a hairline so it holds over busy content,
    /// lighter than the old 2 pt so it frames rather than covers.
    static let outlineWidth: CGFloat = 1.5

    // MARK: - Glyphs

    /// clavier's own icon family: 16 pt grid, 1.25 pt round-cap strokes.
    /// Drawn in code so every glyph shares the exact stroke and no asset
    /// catalog entry can drift from the others.
    enum Glyph: CaseIterable {
        case mark, hints, scroll, appearance, general
        case search, nothing, settings, about, quit, check

        static let stroke: CGFloat = 1.25

        /// Template image tinted by whatever hosts it (menu, toolbar,
        /// image view). The stroke stays `stroke` points at any size, the
        /// way the SVG source uses `non-scaling-stroke`.
        func image(size: CGFloat = 16, stroke: CGFloat = Glyph.stroke) -> NSImage {
            let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { _ in
                let scale = size / 16
                NSColor.black.setStroke()
                NSColor.black.setFill()
                for element in self.elements {
                    let path = element.path.copy() as! NSBezierPath
                    path.transform(using: AffineTransform(scale: scale))
                    if element.filled {
                        path.fill()
                    } else {
                        path.lineWidth = stroke
                        path.lineCapStyle = .round
                        path.lineJoinStyle = .round
                        path.stroke()
                    }
                }
                return true
            }
            image.isTemplate = true
            image.accessibilityDescription = accessibilityName
            return image
        }

        var accessibilityName: String {
            switch self {
            case .mark: return "clavier"
            case .hints: return "Hints"
            case .scroll: return "Scrolling"
            case .appearance: return "Appearance"
            case .general: return "General"
            case .search: return "Search"
            case .nothing: return "Nothing to click"
            case .settings: return "Settings"
            case .about: return "About"
            case .quit: return "Quit"
            case .check: return "Granted"
            }
        }

        private struct Element {
            let path: NSBezierPath
            var filled = false
        }

        // Coordinates are the SVG sources in docs/tmp/mocks/design-system,
        // y-down on the 16 pt grid.
        private var elements: [Element] {
            switch self {
            case .mark:
                return [
                    Element(path: rect(1.5, 3, 13, 11, r: 3)),
                    Element(path: lines([(5, 7.5, 6.5, 7.5), (9.5, 7.5, 11, 7.5), (5.5, 10.5, 10.5, 10.5)])),
                ]
            case .hints:
                return [
                    Element(path: rect(1.5, 3, 8, 5, r: 1.6)),
                    Element(path: rect(6.5, 9, 8, 5, r: 1.6)),
                ]
            case .scroll:
                return [
                    Element(path: rect(4, 1.5, 8, 13, r: 4)),
                    Element(path: lines([(8, 4.5, 8, 7)])),
                ]
            case .appearance:
                // One tag, right half filled: the half-filled "appearance"
                // convention drawn on clavier's own object.
                let right = NSBezierPath()
                right.move(to: NSPoint(x: 8, y: 4))
                right.line(to: NSPoint(x: 12.1, y: 4))
                right.curve(to: NSPoint(x: 14.5, y: 6.4), controlPoint1: NSPoint(x: 13.43, y: 4), controlPoint2: NSPoint(x: 14.5, y: 5.07))
                right.line(to: NSPoint(x: 14.5, y: 9.6))
                right.curve(to: NSPoint(x: 12.1, y: 12), controlPoint1: NSPoint(x: 14.5, y: 10.93), controlPoint2: NSPoint(x: 13.43, y: 12))
                right.line(to: NSPoint(x: 8, y: 12))
                right.close()
                return [
                    Element(path: rect(1.5, 4, 13, 8, r: 2.4)),
                    Element(path: right, filled: true),
                ]
            case .general:
                // The knobs punch through the tracks, so the tracks are
                // drawn as segments that stop at each knob's edge.
                return [
                    Element(path: lines([(2, 5, 3.8, 5), (7.2, 5, 14, 5), (2, 11, 8.8, 11), (12.2, 11, 14, 11)])),
                    Element(path: circle(5.5, 5, 1.7)),
                    Element(path: circle(10.5, 11, 1.7)),
                ]
            case .search:
                return [
                    Element(path: circle(7, 7, 4.6)),
                    Element(path: lines([(10.4, 10.4, 14, 14)])),
                ]
            case .nothing:
                return [
                    Element(path: circle(8, 8, 5.8)),
                    Element(path: lines([(4, 12, 12, 4)])),
                ]
            case .settings:
                return [
                    Element(path: circle(8, 8, 2.2)),
                    Element(path: lines([
                        (8, 1.5, 8, 3.5), (8, 12.5, 8, 14.5), (1.5, 8, 3.5, 8), (12.5, 8, 14.5, 8),
                        (3.4, 3.4, 4.8, 4.8), (11.2, 11.2, 12.6, 12.6), (3.4, 12.6, 4.8, 11.2), (11.2, 4.8, 12.6, 3.4),
                    ])),
                ]
            case .about:
                return [
                    Element(path: circle(8, 8, 6)),
                    Element(path: lines([(8, 7.2, 8, 11)])),
                    Element(path: circle(8, 5, 0.55), filled: true),
                ]
            case .quit:
                // Power symbol: an open arc through the bottom, centred so
                // its ends land at (5, 3.8) and (11, 3.8).
                let arc = NSBezierPath()
                arc.appendArc(withCenter: NSPoint(x: 8, y: 8.41), radius: 5.5, startAngle: 237, endAngle: 303, clockwise: true)
                return [
                    Element(path: arc),
                    Element(path: lines([(8, 1.8, 8, 7.2)])),
                ]
            case .check:
                let tick = NSBezierPath()
                tick.move(to: NSPoint(x: 5.4, y: 8.2))
                tick.line(to: NSPoint(x: 7.2, y: 10))
                tick.line(to: NSPoint(x: 10.6, y: 6.2))
                return [
                    Element(path: circle(8, 8, 6)),
                    Element(path: tick),
                ]
            }
        }

        private func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, r: CGFloat) -> NSBezierPath {
            NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
        }

        private func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> NSBezierPath {
            NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        }

        private func lines(_ segments: [(CGFloat, CGFloat, CGFloat, CGFloat)]) -> NSBezierPath {
            let path = NSBezierPath()
            for (x1, y1, x2, y2) in segments {
                path.move(to: NSPoint(x: x1, y: y1))
                path.line(to: NSPoint(x: x2, y: y2))
            }
            return path
        }
    }
}

extension Image {
    /// A hairline glyph for SwiftUI (Settings toolbar, rows); template, so
    /// it takes the surrounding foreground style.
    init(glyph: DesignSystem.Glyph, size: CGFloat = 16) {
        self.init(nsImage: glyph.image(size: size))
    }
}
