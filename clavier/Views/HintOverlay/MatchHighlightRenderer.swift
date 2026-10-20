import AppKit

/// Stateless helpers for text-search highlight boxes and for finding a hint
/// label's text field inside its glass composition.
///
/// These are factored out of `HintOverlayWindow` to separate rendering concerns
/// from window lifecycle. The window owns the view caches; this module only
/// produces or mutates views.
enum MatchHighlightRenderer {

    /// Outlines a matched text-search element (`frame` in screen
    /// coordinates) in the accent, with a faint fill so the box reads as
    /// "this is the match" without covering the element.
    @MainActor
    static func createHighlightView(frame: CGRect, accent: NSColor) -> NSView {
        createStandaloneHighlight(frame: ScreenGeometry.toWindowLocal(frame), accent: accent)
    }

    /// The same box at a local frame; Preferences draws its preview with this.
    @MainActor
    static func createStandaloneHighlight(frame: CGRect, accent: NSColor) -> NSView {
        let highlightView = NSView(frame: frame)
        highlightView.wantsLayer = true
        highlightView.layer?.borderWidth = DesignSystem.outlineWidth
        highlightView.layer?.borderColor = accent.cgColor
        highlightView.layer?.cornerRadius = DesignSystem.Radius.forHeight(frame.height)
        highlightView.layer?.backgroundColor = accent.withAlphaComponent(0.12).cgColor
        return highlightView
    }

    /// Recursively walks the view hierarchy to find the hint's NSTextField.
    /// The glass composition nests the label two levels deep (outer → glass →
    /// label), so a one-level walk would miss it.
    static func findTextField(in view: NSView) -> NSTextField? {
        if let textField = view as? NSTextField { return textField }
        for subview in view.subviews {
            if let found = findTextField(in: subview) { return found }
        }
        return nil
    }
}
