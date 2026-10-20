import AppKit

/// Creates numbered area label views for the scroll overlay.
///
/// The window owns the identity cache; this is a pure view factory.
enum AreaLabelRenderer {

    /// Inset of the number from the area's top-trailing corner.
    static let cornerInset: CGFloat = 8

    @MainActor
    static func createHintLabel(for numbered: NumberedArea, style: OverlayStyle) -> NSView {
        let view = AreaLabelView(number: numbered.number, style: style)
        let localOrigin = ScreenGeometry.toWindowLocal(
            CGRect(x: numbered.area.frame.maxX - view.frame.width - cornerInset,
                   y: numbered.area.frame.minY + cornerInset,
                   width: view.frame.width, height: view.frame.height)
        )
        view.frame.origin = localOrigin.origin
        return view
    }

    /// The same label, unplaced; Preferences draws its preview with this.
    @MainActor
    static func createStandaloneLabel(number: String, style: OverlayStyle, selected: Bool) -> NSView {
        let view = AreaLabelView(number: number, style: style)
        view.isSelected = selected
        return view
    }

    @MainActor
    static func updateNumber(on view: NSView, to newNumber: String) {
        (view as? AreaLabelView)?.number = newNumber
    }

    @MainActor
    static func setSelected(_ selected: Bool, on view: NSView) {
        (view as? AreaLabelView)?.isSelected = selected
    }
}

/// A scroll number on neutral glass that takes the accent once its area is
/// selected, so the accent marks the one area the keys will move.
@MainActor
private final class AreaLabelView: NSView {
    private let label = NSTextField(labelWithString: "")
    private let accentTint = NSView()
    private let style: OverlayStyle

    var number: String {
        get { label.stringValue }
        set { label.stringValue = newValue }
    }

    var isSelected = false {
        didSet {
            accentTint.isHidden = !isSelected
            label.textColor = isSelected ? style.textColor : DesignSystem.Ink.primary
        }
    }

    init(number: String, style: OverlayStyle) {
        self.style = style
        label.stringValue = number
        label.font = DesignSystem.Typeface.tag(style.fontSize)
        label.alignment = .center
        label.backgroundColor = .clear
        label.isBordered = false
        label.isBezeled = false
        label.drawsBackground = false
        label.sizeToFit()

        // Never narrower than tall, so single digits sit in a square.
        let height = ceil(label.frame.height + style.paddingY * 2)
        let width = max(ceil(label.frame.width + style.paddingX * 2), height)
        super.init(frame: CGRect(x: 0, y: 0, width: width, height: height))
        wantsLayer = true

        let radius = DesignSystem.Radius.forHeight(height)
        let glass = GlassBackdrop.make(
            size: bounds.size,
            cornerRadius: radius,
            tintColor: .windowBackgroundColor,
            tintAlpha: 0.38,
            borderAlpha: 0,
            rim: .specular(top: style.edgeOpacity, bottom: 0.12),
            shadow: true
        )
        addSubview(glass)

        accentTint.frame = bounds
        accentTint.wantsLayer = true
        accentTint.layer?.backgroundColor = style.accentColor.withAlphaComponent(style.tintOpacity).cgColor
        accentTint.isHidden = true
        // Inside the blur (which clips to the radius) and above its neutral
        // tint, the way a hint tag stacks its accent tint.
        (glass.subviews.first ?? glass).addSubview(accentTint)

        label.frame = CGRect(x: 0, y: ((height - label.frame.height) / 2).rounded(), width: width, height: label.frame.height)
        addSubview(label)
        isSelected = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
