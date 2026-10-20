import SwiftUI
import AppKit

/// The whole overlay in miniature (a tag mid-typing, a search match, a
/// selected scroll area, the bar), each piece drawn by the overlay's own
/// renderers from the same styles the overlay loads, so the preview cannot
/// drift from what appears on screen.
struct OverlayPreviewView: View {
    let hintStyle: OverlayStyle
    let scrollStyle: OverlayStyle
    let token: String

    var body: some View {
        ZStack {
            PreviewBackdrop()
            RenderedOverlay(hintStyle: hintStyle, scrollStyle: scrollStyle, token: token)
        }
        .frame(height: 160)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel("Preview of hint tags, a search match, a scroll number and the search bar")
    }
}

/// A desktop-like wash so the glass and tint have something to sit on.
private struct PreviewBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let light = [Color(red: 0.79, green: 0.84, blue: 0.91), Color(red: 0.91, green: 0.85, blue: 0.81), Color(red: 0.73, green: 0.79, blue: 0.71)]
        let dark = [Color(red: 0.11, green: 0.16, blue: 0.27), Color(red: 0.23, green: 0.16, blue: 0.23), Color(red: 0.12, green: 0.2, blue: 0.19)]
        LinearGradient(colors: colorScheme == .dark ? dark : light, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

private struct RenderedOverlay: NSViewRepresentable {
    let hintStyle: OverlayStyle
    let scrollStyle: OverlayStyle
    let token: String

    func makeNSView(context: Context) -> PreviewCanvas { PreviewCanvas() }

    func updateNSView(_ view: PreviewCanvas, context: Context) {
        view.configure(hintStyle: hintStyle, scrollStyle: scrollStyle, token: token)
    }

    /// Lays the pieces out at fixed spots relative to its own size.
    final class PreviewCanvas: NSView {
        private var pieces: [NSView] = []
        private let bar = SearchBarView()
        private var hintTag: NSView?
        private var button: NSView?
        private var match: (element: NSView, box: NSView)?
        private var area: (box: NSView, number: NSView)?

        override var isFlipped: Bool { true }

        func configure(hintStyle: OverlayStyle, scrollStyle: OverlayStyle, token: String) {
            pieces.forEach { $0.removeFromSuperview() }

            let tag = HintLabelRenderer.createStandaloneLabel(
                text: token,
                typedPrefix: String(token.prefix(1)),
                style: hintStyle,
                tailSide: .right
            )
            let button = Self.fakeControl("Open")
            let element = Self.fakeControl("Settings")
            let box = MatchHighlightRenderer.createStandaloneHighlight(
                frame: element.frame.insetBy(dx: -2, dy: -2),
                accent: hintStyle.accentColor
            )
            let areaBox = NSView(frame: CGRect(x: 0, y: 0, width: 120, height: 76))
            SelectionHighlightRenderer.applyActiveStyle(areaBox, style: scrollStyle)
            let number = AreaLabelRenderer.createStandaloneLabel(number: "1", style: scrollStyle, selected: true)

            bar.accent = hintStyle.accentColor
            bar.apply(HintScene.Bar(
                icon: .search,
                body: .query("set"),
                segments: [.count(MatchCountPresenter.style(forCount: 3))]
            ))

            self.hintTag = tag
            self.button = button
            self.match = (element, box)
            self.area = (areaBox, number)
            pieces = [button, tag, element, box, areaBox, number, bar]
            pieces.forEach { addSubview($0) }
            needsLayout = true
        }

        override func layout() {
            super.layout()
            guard let tag = hintTag, let button, let match, let area else { return }
            let w = bounds.width

            button.setFrameOrigin(CGPoint(x: 44 + tag.frame.width + 6, y: 26))
            tag.setFrameOrigin(CGPoint(x: 44, y: (button.frame.midY - tag.frame.height / 2).rounded()))

            match.element.setFrameOrigin(CGPoint(x: (w * 0.42).rounded(), y: 24))
            match.box.frame = match.element.frame.insetBy(dx: -2, dy: -2)

            area.box.setFrameOrigin(CGPoint(x: w - area.box.frame.width - 32, y: 16))
            area.number.setFrameOrigin(CGPoint(
                x: area.box.frame.maxX - area.number.frame.width - AreaLabelRenderer.cornerInset,
                y: area.box.frame.minY + AreaLabelRenderer.cornerInset
            ))

            bar.setFrameOrigin(CGPoint(
                x: ((w - bar.frame.width) / 2).rounded(),
                y: bounds.height - bar.frame.height - 16
            ))
        }

        /// A stand-in for an app's control for the overlay to point at.
        private static func fakeControl(_ title: String) -> NSView {
            let label = NSTextField(labelWithString: title)
            label.font = .systemFont(ofSize: 12)
            label.textColor = .labelColor
            label.sizeToFit()
            let view = NSView(frame: CGRect(x: 0, y: 0, width: ceil(label.frame.width + 20), height: 22))
            view.wantsLayer = true
            view.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
            view.layer?.cornerRadius = 6
            view.layer?.borderWidth = 0.5
            view.layer?.borderColor = NSColor.separatorColor.cgColor
            label.frame.origin = CGPoint(x: 10, y: ((22 - label.frame.height) / 2).rounded())
            view.addSubview(label)
            return view
        }
    }
}
