import AppKit

/// The glass capsule that carries hint mode's chrome: a leading glyph, the
/// typed query or a status message, and trailing info (match count,
/// continuous countdown, a keycap, help).
///
/// One glass layer and nothing glassy inside it: every word is plain SF
/// Mono in label ink, and only the caret, countdown and "Why?" take the
/// accent. Lays out a `HintScene.Bar` and nothing more; what to show is
/// decided by the scene.
@MainActor
final class SearchBarView: NSView {
    static let height: CGFloat = 36
    /// Proportional to the height so the glyph sits where the capsule's
    /// curve flattens out.
    private static let inset: CGFloat = (height * 0.36).rounded()
    private static let glyphSize: CGFloat = 14
    private static let gap: CGFloat = 10
    /// Minimum space between the body and the trailing info.
    private static let trailingLead: CGFloat = 14
    private static let trailingGap: CGFloat = 8
    /// Keeps the bar from twitching narrower and wider on every keystroke of
    /// a short query.
    private static let minimumWidth: CGFloat = 200

    var onHelp: (() -> Void)?

    /// The user's hint colour; the bar's only colour besides the alert.
    var accent: NSColor = .controlAccentColor {
        didSet {
            guard accent != oldValue else { return }
            caret.layer?.backgroundColor = accent.cgColor
            ring.tint = accent
            helpText.textColor = accent
        }
    }

    private var glass: NSView?
    private let glyphView = NSImageView()
    private let spinner = HairlineSpinner(size: glyphSize)
    private let primaryText = NSTextField(labelWithString: "")
    private let detailText = NSTextField(labelWithString: "")
    private let caret = NSView()
    private let countText = NSTextField(labelWithString: "")
    private let ring = CountdownRingView()
    private let countdownText = NSTextField(labelWithString: "")
    private let keycap = KeycapView()
    private let helpText = ClickableText(labelWithString: "")

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: Self.minimumWidth, height: Self.height))
        wantsLayer = true
        layer?.masksToBounds = false
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = 0.16
        layer?.shadowRadius = 12
        layer?.shadowOffset = CGSize(width: 0, height: -8)

        glyphView.imageScaling = .scaleNone
        glyphView.contentTintColor = DesignSystem.Ink.secondary

        for field in [primaryText, detailText, countText, countdownText, helpText] {
            field.backgroundColor = .clear
            field.isBordered = false
            field.drawsBackground = false
            field.lineBreakMode = .byTruncatingTail
        }
        let trailingFont = DesignSystem.Typeface.bar(DesignSystem.Typeface.barTrailingSize)
        detailText.font = trailingFont
        detailText.textColor = DesignSystem.Ink.secondary
        countText.font = trailingFont
        countdownText.font = trailingFont
        countdownText.textColor = DesignSystem.Ink.secondary
        helpText.font = trailingFont
        helpText.onClick = { [weak self] in self?.onHelp?() }

        caret.wantsLayer = true

        for view in [glyphView, spinner, primaryText, detailText, caret, countText, ring, countdownText, keycap, helpText] {
            addSubview(view)
        }
        caret.layer?.backgroundColor = accent.cgColor
        ring.tint = accent
        helpText.textColor = accent
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Lay out `bar`; the view resizes itself and returns its new size so the
    /// host can recentre it.
    @discardableResult
    func apply(_ bar: HintScene.Bar) -> CGSize {
        let midY = Self.height / 2

        applyGlyph(bar.icon)
        let glyphFrame = CGRect(x: Self.inset, y: midY - Self.glyphSize / 2, width: Self.glyphSize, height: Self.glyphSize)
        glyphView.frame = glyphFrame
        spinner.frame = glyphFrame
        let bodyEnd = applyBody(bar.body, startingAt: glyphFrame.maxX + Self.gap, midY: midY)

        let trailing = trailingViews(for: bar.segments)
        let trailingWidth = trailing.reduce(0) { $0 + $1.frame.width } + Self.trailingGap * CGFloat(max(trailing.count - 1, 0))
        let contentEnd = trailing.isEmpty ? bodyEnd : bodyEnd + Self.trailingLead + trailingWidth
        let width = max(ceil(contentEnd + Self.inset), Self.minimumWidth)

        // Trailing info hugs the end even when the minimum width adds slack,
        // so the count sits where the eye expects it.
        var x = width - Self.inset - trailingWidth
        for view in trailing {
            view.frame.origin = CGPoint(x: x, y: ((Self.height - view.frame.height) / 2).rounded())
            x = view.frame.maxX + Self.trailingGap
        }

        if frame.width != width || glass == nil {
            setFrameSize(CGSize(width: width, height: Self.height))
            rebuildGlass()
        }
        return frame.size
    }

    private func applyGlyph(_ icon: HintScene.Bar.Icon) {
        let glyph: DesignSystem.Glyph?
        switch icon {
        case .search: glyph = .search
        case .nothingToClick: glyph = .nothing
        case .progress: glyph = nil
        }
        if let glyph {
            spinner.stop()
            glyphView.isHidden = false
            glyphView.image = glyph.image(size: Self.glyphSize)
        } else {
            glyphView.isHidden = true
            spinner.start()
        }
    }

    private func applyBody(_ body: HintScene.Bar.Body, startingAt start: CGFloat, midY: CGFloat) -> CGFloat {
        caret.isHidden = true
        detailText.isHidden = true

        primaryText.font = DesignSystem.Typeface.bar()
        switch body {
        case .query(let text), .message(let text, _):
            primaryText.textColor = DesignSystem.Ink.primary
            primaryText.stringValue = text
        case .placeholder(let text):
            primaryText.textColor = DesignSystem.Ink.tertiary
            primaryText.stringValue = text
        }
        primaryText.sizeToFit()
        primaryText.frame.origin = CGPoint(x: start, y: (midY - primaryText.frame.height / 2).rounded())
        var x = primaryText.frame.maxX

        if case .query = body {
            let height = (DesignSystem.Typeface.barSize * 1.1).rounded()
            caret.isHidden = false
            caret.frame = CGRect(x: x + 1, y: (midY - height / 2).rounded(), width: 1.5, height: height)
            startCaretBlink()
            x = caret.frame.maxX
        }

        if case .message(_, let detail?) = body {
            detailText.isHidden = false
            detailText.stringValue = detail
            detailText.sizeToFit()
            detailText.frame.origin = CGPoint(x: x + Self.trailingGap, y: (midY - detailText.frame.height / 2).rounded())
            x = detailText.frame.maxX
        }
        return x
    }

    private func trailingViews(for segments: [HintScene.Bar.Segment]) -> [NSView] {
        for view in [countText, ring, countdownText, keycap, helpText] as [NSView] {
            view.isHidden = true
        }
        var views: [NSView] = []
        for segment in segments {
            switch segment {
            case .count(let style):
                countText.stringValue = style.labelText
                countText.textColor = style.labelColor
                countText.sizeToFit()
                views.append(countText)
            case .continuous(let countdown):
                ring.update(countdown)
                views.append(ring)
                if let countdown {
                    countdownText.stringValue = "\(countdown.secondsLeft)s"
                    countdownText.sizeToFit()
                    views.append(countdownText)
                }
            case .help(let title):
                helpText.stringValue = title
                helpText.sizeToFit()
                views.append(helpText)
            case .keycap(let key):
                keycap.text = key
                views.append(keycap)
            }
        }
        for view in views { view.isHidden = false }
        return views
    }

    private func startCaretBlink() {
        guard let layer = caret.layer, layer.animation(forKey: "blink") == nil,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let blink = CAKeyframeAnimation(keyPath: "opacity")
        blink.values = [1, 0]
        blink.keyTimes = [0, 0.5]
        blink.calculationMode = .discrete
        blink.duration = 1.1
        blink.repeatCount = .infinity
        layer.add(blink, forKey: "blink")
    }

    private func rebuildGlass() {
        glass?.removeFromSuperview()
        let backdrop = GlassBackdrop.make(
            size: bounds.size,
            cornerRadius: Self.height / 2,
            tintColor: .windowBackgroundColor,
            tintAlpha: 0.38,
            borderAlpha: 0,
            material: .popover,
            rim: .specular(top: 0.45, bottom: 0.06),
            shadow: false
        )
        addSubview(backdrop, positioned: .below, relativeTo: nil)
        glass = backdrop
        layer?.shadowPath = CGPath(
            roundedRect: bounds,
            cornerWidth: Self.height / 2,
            cornerHeight: Self.height / 2,
            transform: nil
        )
    }
}

/// Plain accent text that acts on the first click; the bar never becomes
/// key, so a button's usual activation rules would swallow it.
@MainActor
private final class ClickableText: NSTextField {
    var onClick: (() -> Void)?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { onClick != nil }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard onClick != nil, !isHidden, frame.contains(point) else { return nil }
        return self
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }
}

/// A key legend drawn as a hairline keycap: outline only, so it reads as
/// "a key" without becoming a second surface inside the glass.
@MainActor
final class KeycapView: NSView {
    private let label = NSTextField(labelWithString: "")
    private let outline = CAShapeLayer()

    var text: String = "" {
        didSet {
            label.stringValue = text
            label.sizeToFit()
            let height = ceil(label.frame.height + 2)
            setFrameSize(CGSize(width: ceil(label.frame.width + 10), height: height))
            label.frame.origin = CGPoint(x: 5, y: ((height - label.frame.height) / 2).rounded())
            needsLayout = true
        }
    }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        label.font = DesignSystem.Typeface.keycap()
        label.textColor = DesignSystem.Ink.secondary
        label.backgroundColor = .clear
        label.isBordered = false
        label.drawsBackground = false
        addSubview(label)
        outline.fillColor = nil
        outline.lineWidth = 1
        layer?.addSublayer(outline)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layout() {
        super.layout()
        outline.frame = bounds
        outline.path = CGPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 4.5, cornerHeight: 4.5, transform: nil)
        outline.strokeColor = DesignSystem.Ink.hairline.cgColor
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsLayout = true
    }
}

/// A hairline arc that turns in place of the leading glyph while the bar
/// waits on an app.
@MainActor
private final class HairlineSpinner: NSView {
    private let arc = CAShapeLayer()

    init(size: CGFloat) {
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        wantsLayer = true
        let scale = size / 16
        let radius = 5.8 * scale
        arc.frame = bounds
        arc.path = CGPath(ellipseIn: bounds.insetBy(dx: bounds.width / 2 - radius, dy: bounds.height / 2 - radius), transform: nil)
        arc.fillColor = nil
        arc.lineWidth = DesignSystem.Glyph.stroke
        arc.lineCap = .round
        arc.strokeEnd = 0.6
        layer?.addSublayer(arc)
        isHidden = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layout() {
        super.layout()
        arc.strokeColor = DesignSystem.Ink.secondary.cgColor
    }

    func start() {
        isHidden = false
        needsLayout = true
        guard arc.animation(forKey: "spin") == nil,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        // Rotate the arc's own layer about its centre; the view's backing
        // layer is anchored at its origin.
        arc.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        arc.position = CGPoint(x: bounds.midX, y: bounds.midY)
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = -2 * Double.pi
        spin.duration = 0.9
        spin.repeatCount = .infinity
        arc.add(spin, forKey: "spin")
    }

    func stop() {
        arc.removeAnimation(forKey: "spin")
        isHidden = true
    }
}

/// A ring in the accent that drains with continuous mode's
/// auto-deactivation timer; an ∞ in its place when there is no timer.
@MainActor
private final class CountdownRingView: NSView {
    private static let size: CGFloat = 14
    private static let lineWidth: CGFloat = 1.5

    var tint: NSColor = .controlAccentColor {
        didSet { applyColors() }
    }

    private let track = CAShapeLayer()
    private let progress = CAShapeLayer()
    private let glyph = NSTextField(labelWithString: "∞")
    private var shown: HintScene.Countdown?

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: Self.size, height: Self.size))
        wantsLayer = true

        // Start at 12 o'clock and run clockwise (y-up layer space), so the
        // ring empties the way a clock hand sweeps.
        let center = CGPoint(x: Self.size / 2, y: Self.size / 2)
        let path = CGMutablePath()
        path.addArc(center: center, radius: Self.size / 2 - 1, startAngle: .pi / 2, endAngle: .pi / 2 - 2 * .pi, clockwise: true)
        for shape in [track, progress] {
            shape.frame = bounds
            shape.path = path
            shape.fillColor = nil
            shape.lineWidth = Self.lineWidth
            shape.lineCap = .round
            layer?.addSublayer(shape)
        }

        glyph.font = DesignSystem.Typeface.bar(DesignSystem.Typeface.barTrailingSize)
        glyph.alignment = .center
        glyph.backgroundColor = .clear
        glyph.isBordered = false
        glyph.drawsBackground = false
        glyph.sizeToFit()
        glyph.frame = CGRect(
            x: ((Self.size - glyph.frame.width) / 2).rounded(),
            y: ((Self.size - glyph.frame.height) / 2).rounded(),
            width: glyph.frame.width,
            height: glyph.frame.height
        )
        addSubview(glyph)
        applyColors()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    private func applyColors() {
        track.strokeColor = DesignSystem.Ink.hairline.cgColor
        progress.strokeColor = tint.cgColor
        glyph.textColor = tint
    }

    func update(_ countdown: HintScene.Countdown?) {
        defer { shown = countdown }
        guard let countdown else {
            track.isHidden = true
            progress.isHidden = true
            glyph.isHidden = false
            return
        }
        glyph.isHidden = true
        track.isHidden = false
        progress.isHidden = false
        guard countdown != shown else { return }

        // Ticks arrive once a second with the whole seconds left; draining
        // toward the next tick's value over that second keeps the ring
        // moving continuously and lets it reach empty exactly at
        // deactivation instead of a second late.
        let from = countdown.fraction
        let to = HintScene.Countdown(
            secondsLeft: countdown.secondsLeft - 1,
            totalSeconds: countdown.totalSeconds
        ).fraction

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        progress.strokeEnd = to
        CATransaction.commit()

        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            progress.strokeEnd = from
            return
        }
        let drain = CABasicAnimation(keyPath: "strokeEnd")
        drain.fromValue = from
        drain.toValue = to
        drain.duration = 1
        drain.timingFunction = CAMediaTimingFunction(name: .linear)
        progress.add(drain, forKey: "drain")
    }
}

/// Small borderless panel that hosts the bar above the overlay.
///
/// A window of its own, rather than a subview of the desktop-sized overlay,
/// so the bar alone can take a click (the "Why?" segment) while the overlay
/// keeps ignoring the mouse everywhere else.
@MainActor
final class HintBarPanel: NSPanel {
    /// Room for the bar's outer shadow, which a tight window would clip.
    private static let shadowMargin: CGFloat = 32
    /// Distance from the bottom of the main display.
    private static let bottomOffset: CGFloat = 80

    let barView = SearchBarView()

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        level = .screenSaver
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let root = NSView()
        root.wantsLayer = true
        contentView = root
        barView.isHidden = true
        root.addSubview(barView)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// The bar is anchored to the main display because it is global chrome
    /// the user types into, regardless of which display the hints are on.
    func apply(_ bar: HintScene.Bar) {
        let size = barView.apply(bar)
        let screen = NSScreen.main?.frame ?? .zero
        let margin = Self.shadowMargin
        let frame = CGRect(
            x: (screen.midX - size.width / 2 - margin).rounded(),
            y: screen.minY + Self.bottomOffset - margin,
            width: size.width + margin * 2,
            height: size.height + margin * 2
        )
        if self.frame != frame {
            setFrame(frame, display: false)
        }
        barView.setFrameOrigin(CGPoint(x: margin, y: margin))
        ignoresMouseEvents = !bar.segments.contains {
            if case .help = $0 { return true }
            return false
        }
    }

    func setBarVisible(_ visible: Bool) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard let layer = barView.layer else {
            barView.isHidden = !visible
            return
        }
        let fadingOut = layer.animation(forKey: "barDisappear") != nil
        if visible {
            guard barView.isHidden || fadingOut else { return }
        } else {
            guard !barView.isHidden, !fadingOut else { return }
        }
        layer.removeAnimation(forKey: "barDisappear")

        if visible {
            barView.isHidden = false
            barView.alphaValue = 1
            guard !reduceMotion else { return }

            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1

            // AppKit pins a backing layer's anchor to its origin, so scale
            // about the centre explicitly or the bar grows out of its corner.
            let center = CGPoint(x: barView.bounds.midX, y: barView.bounds.midY)
            var from = CATransform3DMakeTranslation(center.x, center.y, 0)
            from = CATransform3DScale(from, 0.96, 0.96, 1)
            from = CATransform3DTranslate(from, -center.x, -center.y, 0)
            let scale = CABasicAnimation(keyPath: "transform")
            scale.fromValue = NSValue(caTransform3D: from)
            scale.toValue = NSValue(caTransform3D: CATransform3DIdentity)

            let group = CAAnimationGroup()
            group.animations = [fade, scale]
            group.duration = 0.12
            group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(group, forKey: "barAppear")
        } else {
            ignoresMouseEvents = true
            guard !reduceMotion else {
                barView.isHidden = true
                return
            }
            fadeOut(layer)
        }
    }

    /// Fade the bar out; the overlay calls this when the session ends.
    func dismissBar() {
        ignoresMouseEvents = true
        guard !barView.isHidden, let layer = barView.layer,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        fadeOut(layer)
    }

    private func fadeOut(_ layer: CALayer) {
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            MainActor.assumeIsolated {
                guard let self, layer.animation(forKey: "barDisappear") == nil, self.barView.alphaValue == 0 else { return }
                self.barView.isHidden = true
                self.barView.alphaValue = 1
            }
        }
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = layer.presentation()?.opacity ?? 1
        fade.toValue = 0
        fade.duration = 0.1
        fade.timingFunction = CAMediaTimingFunction(name: .easeIn)
        barView.alphaValue = 0
        layer.add(fade, forKey: "barDisappear")
        CATransaction.commit()
    }
}
