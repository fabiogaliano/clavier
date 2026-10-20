import AppKit

/// Manages the selection border overlay for the active scroll area.
///
/// The window creates the highlight view once at setup time and passes it here
/// to update. This keeps the frame/visibility mutation out of the window's
/// orchestration methods.
enum SelectionHighlightRenderer {

    /// Show the highlight border around the selected area and dim all others.
    @MainActor
    static func select(
        area numbered: NumberedArea,
        highlightView: NSView?,
        hintViews: [AreaIdentity: NSView]
    ) {
        highlightView?.frame = ScreenGeometry.toWindowLocal(numbered.area.frame)
        highlightView?.isHidden = false

        for (identity, view) in hintViews {
            let selected = identity == numbered.identity
            AreaLabelRenderer.setSelected(selected, on: view)
            view.alphaValue = selected ? 1.0 : 0.35
        }
    }

    /// Hide the highlight and restore all hint view opacity.
    @MainActor
    static func clearSelection(
        highlightView: NSView?,
        hintViews: [AreaIdentity: NSView]
    ) {
        highlightView?.isHidden = true
        for (_, view) in hintViews {
            AreaLabelRenderer.setSelected(false, on: view)
            view.alphaValue = 1.0
        }
    }

    /// Applies the visual style to the shared highlight view, once at setup
    /// with the session's style snapshot.
    @MainActor
    static func applyActiveStyle(_ view: NSView?, style: OverlayStyle) {
        guard let view = view else { return }
        view.wantsLayer = true
        view.layer?.borderColor = style.accentColor.cgColor
        view.layer?.borderWidth = DesignSystem.outlineWidth
        view.layer?.cornerRadius = DesignSystem.Radius.cap
    }
}
