import AppKit
import CoreText
import ScreenSaver

/// Screensaver view that mirrors Apple's Word of the Day UX:
///
///   * pastel gradient background
///   * bold dark "headword" anchored to the left third of the screen
///   * small light "secondary" (furigana / pronunciation) tucked directly
///     under the headword
///   * "tertiary" sense line below, wrapping across the lower half
///   * 3-5 faint ghost copies of other entries' primaries drifting slowly
///     across the background at varied sizes
///
/// All language-specific assumptions live in the bundled wordlist + the
/// `WotDTheme` struct; the rendering itself is generic.
@objc(CustomWordOfTheDayView)
public final class CustomWordOfTheDayView: ScreenSaverView {

    // MARK: - State

    private let selector: EntrySelector?
    private let loadError: String?
    private var current: WordEntry?
    private var theme: WotDTheme = .blueDay
    private let entryInterval: TimeInterval = 12
    private var lastEntryRotation: Date = .distantPast

    // MARK: - Layers

    private let backgroundLayer = CAGradientLayer()
    private let primaryLayer = CATextLayer()
    private let secondaryLayer = CATextLayer()
    private let tertiaryLayer = CATextLayer()
    private var ghostLayers: [CATextLayer] = []

    // MARK: - Lifecycle

    public override init?(frame: NSRect, isPreview: Bool) {
        let bundle = Bundle(for: CustomWordOfTheDayView.self)
        if let url = bundle.url(forResource: "wordlist", withExtension: "json") {
            do {
                let list = try JSONWordList(contentsOf: url)
                self.selector = EntrySelector(list)
                self.loadError = nil
            } catch {
                self.selector = nil
                self.loadError = "wordlist.json failed to load: \(error)"
            }
        } else {
            self.selector = nil
            self.loadError = "wordlist.json missing from .saver bundle"
        }

        super.init(frame: frame, isPreview: isPreview)
        wantsLayer = true
        layer = CALayer()
        setupLayers()
        rotateEntry(force: true)
        spawnGhosts()
        animationTimeInterval = 1.0 / 30.0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Setup

    private func setupLayers() {
        guard let root = layer else { return }

        backgroundLayer.frame = bounds
        applyGradient()
        root.addSublayer(backgroundLayer)

        let scale = NSScreen.main?.backingScaleFactor ?? 2

        // Ghost layers go behind the foreground but above the gradient.
        for _ in 0..<5 {
            let ghost = CATextLayer()
            ghost.contentsScale = scale
            ghost.alignmentMode = .center
            ghost.isWrapped = false
            ghost.foregroundColor = theme.ghostColor.cgColor
            ghost.opacity = 0
            root.addSublayer(ghost)
            ghostLayers.append(ghost)
        }

        for textLayer in [primaryLayer, secondaryLayer, tertiaryLayer] {
            textLayer.contentsScale = scale
            textLayer.isWrapped = true
            textLayer.truncationMode = .end
            textLayer.alignmentMode = .left
            root.addSublayer(textLayer)
        }
        primaryLayer.foregroundColor = theme.primaryColor.cgColor
        secondaryLayer.foregroundColor = theme.secondaryColor.cgColor
        tertiaryLayer.foregroundColor = theme.tertiaryColor.cgColor
    }

    private func applyGradient() {
        backgroundLayer.colors = [theme.topColor.cgColor, theme.bottomColor.cgColor]
        backgroundLayer.startPoint = CGPoint(x: 0.0, y: 1.0)
        backgroundLayer.endPoint = CGPoint(x: 1.0, y: 0.0)
    }

    // MARK: - Layout

    public override func layout() {
        super.layout()
        backgroundLayer.frame = bounds
        layoutForeground()
        relayoutGhosts(reset: false)
    }

    public override func resize(withOldSuperviewSize oldSize: NSSize) {
        super.resize(withOldSuperviewSize: oldSize)
        backgroundLayer.frame = bounds
        layoutForeground()
        relayoutGhosts(reset: true)
    }

    private func layoutForeground() {
        guard bounds.width > 0, bounds.height > 0 else { return }

        let primary: String
        let secondary: String?
        let tertiary: String?
        if let entry = current {
            primary = entry.primary
            secondary = entry.secondary
            tertiary = entry.tertiary
        } else if let loadError {
            primary = "Custom WotD"
            secondary = nil
            tertiary = loadError
        } else {
            primary = "Custom WotD"
            secondary = "loading…"
            tertiary = nil
        }

        let h = bounds.height
        let w = bounds.width

        let leftMargin = w * 0.10
        let rightMargin = w * 0.08
        let availableWidth = w - leftMargin - rightMargin

        let secondaryPt = h * 0.045
        let tertiaryPt = h * 0.038

        // Find the largest primary font size that lets the string fit in
        // ≤ 2 lines of `availableWidth`. Short strings stay headline-sized;
        // long strings (assembly mnemonics, sentences) shrink and may wrap.
        let primaryFit = sizePrimary(
            primary, maxWidth: availableWidth, baseHeight: h, weight: theme.primaryWeight
        )

        primaryLayer.string = NSAttributedString(string: primary, attributes: [
            .font: roundedFont(size: primaryFit.fontSize, weight: theme.primaryWeight),
            .foregroundColor: theme.primaryColor,
        ])
        secondaryLayer.string = secondary.map { text in
            NSAttributedString(string: text, attributes: [
                .font: roundedFont(size: secondaryPt, weight: .regular),
                .foregroundColor: theme.secondaryColor,
                .kern: secondaryPt * 0.15 as NSNumber,
            ])
        }
        tertiaryLayer.string = tertiary.map { text in
            NSAttributedString(string: text, attributes: [
                .font: roundedFont(size: tertiaryPt, weight: .regular),
                .foregroundColor: theme.tertiaryColor,
            ])
        }
        secondaryLayer.isHidden = (secondary == nil)
        tertiaryLayer.isHidden = (tertiary == nil)

        let primaryH = primaryFit.fontSize * 1.2 * CGFloat(primaryFit.lineCount)
        let baselineY = h * 0.62

        primaryLayer.frame = CGRect(x: leftMargin, y: baselineY,
                                    width: availableWidth, height: primaryH)

        let indent = leftMargin + primaryFit.fontSize * 0.08
        var cursorY = baselineY

        if secondary != nil {
            let secondaryH = secondaryPt * 1.4
            cursorY -= secondaryH + h * 0.005
            secondaryLayer.frame = CGRect(x: indent, y: cursorY,
                                          width: availableWidth, height: secondaryH)
        }

        if tertiary != nil {
            let tertiaryH = tertiaryPt * 1.5 * 3
            cursorY -= tertiaryH + h * 0.03
            tertiaryLayer.frame = CGRect(x: indent, y: cursorY,
                                         width: availableWidth, height: tertiaryH)
        }
    }

    /// Pick a primary font size + line count so the headword fits in at most
    /// two lines of `maxWidth`. Iterates from a headline base size down to a
    /// readable floor — past that, allows wrapping to two lines; past that,
    /// CATextLayer's `truncationMode = .end` adds an ellipsis.
    private func sizePrimary(_ text: String, maxWidth: CGFloat,
                             baseHeight h: CGFloat,
                             weight: NSFont.Weight) -> (fontSize: CGFloat, lineCount: Int) {
        let baseSize = h * 0.22
        let oneLineMin = h * 0.09
        let twoLineMin = h * 0.06

        // First pass: shrink while still on one line.
        var size = baseSize
        while size > oneLineMin {
            let font = roundedFont(size: size, weight: weight)
            let width = (text as NSString).size(withAttributes: [.font: font]).width
            if width <= maxWidth { return (size, 1) }
            size *= 0.94
        }

        // Second pass: allow wrapping to two lines.
        size = max(size, twoLineMin)
        while size > twoLineMin {
            let font = roundedFont(size: size, weight: weight)
            let attr = NSAttributedString(string: text, attributes: [.font: font])
            let bbox = attr.boundingRect(
                with: NSSize(width: maxWidth, height: CGFloat.greatestFiniteMagnitude),
                options: [NSString.DrawingOptions.usesLineFragmentOrigin,
                          NSString.DrawingOptions.usesFontLeading]
            )
            if bbox.height <= size * 2.6 { return (size, 2) }
            size *= 0.94
        }
        return (twoLineMin, 2)
    }

    private func roundedFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        if let descriptor = NSFont.systemFont(ofSize: size, weight: weight)
            .fontDescriptor.withDesign(.rounded) {
            return NSFont(descriptor: descriptor, size: size)
                ?? NSFont.systemFont(ofSize: size, weight: weight)
        }
        return NSFont.systemFont(ofSize: size, weight: weight)
    }

    // MARK: - Ghosts

    private struct GhostConfig {
        let entry: WordEntry
        let fontSize: CGFloat
        let startX: CGFloat
        let endX: CGFloat
        let y: CGFloat
        let duration: TimeInterval
        let opacity: Float
    }

    private func spawnGhosts() {
        relayoutGhosts(reset: true)
    }

    private func relayoutGhosts(reset: Bool) {
        guard !ghostLayers.isEmpty, bounds.width > 0 else { return }
        let h = bounds.height
        let w = bounds.width

        for (index, ghost) in ghostLayers.enumerated() {
            let cfg = randomGhostConfig(slot: index, width: w, height: h)
            populate(ghost, with: cfg)
            // First-paint each ghost at a random progress fraction so the
            // screen looks populated immediately instead of slowly spawning
            // words from offscreen.
            let initialProgress = CGFloat.random(in: 0.05...0.85)
            let startPosition = cfg.startX + (cfg.endX - cfg.startX) * initialProgress
            ghost.position = CGPoint(x: startPosition, y: cfg.y)
            ghost.opacity = cfg.opacity

            if reset {
                ghost.removeAllAnimations()
                animateGhost(ghost, config: cfg, fromProgress: initialProgress)
            }
        }
    }

    private func populate(_ ghost: CATextLayer, with cfg: GhostConfig) {
        let attr = NSAttributedString(string: cfg.entry.primary, attributes: [
            .font: roundedFont(size: cfg.fontSize, weight: .bold),
            .foregroundColor: theme.ghostColor,
        ])
        ghost.string = attr
        let size = attr.boundingRect(
            with: NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude),
            options: [NSString.DrawingOptions.usesLineFragmentOrigin]
        ).size
        ghost.bounds = CGRect(origin: .zero, size: CGSize(width: size.width + 16, height: size.height + 8))
    }

    private func randomGhostConfig(slot: Int, width w: CGFloat, height h: CGFloat) -> GhostConfig {
        let pool = selector?.entries ?? []
        let entry = pool.randomElement() ?? WordEntry(primary: "言葉", secondary: "ことば", tertiary: "word")
        let fontSize = h * CGFloat.random(in: 0.10...0.28)
        // Alternate slots between drifting left→right and right→left so the
        // motion field doesn't feel one-directional.
        let leftToRight = slot.isMultiple(of: 2)
        let startX = leftToRight ? -w * 0.2 : w * 1.2
        let endX = leftToRight ? w * 1.2 : -w * 0.2
        let y = h * CGFloat.random(in: 0.15...0.90)
        let duration = TimeInterval.random(in: 45...85)
        let opacity = Float.random(in: 0.18...0.45)
        return GhostConfig(entry: entry, fontSize: fontSize, startX: startX, endX: endX, y: y,
                           duration: duration, opacity: opacity)
    }

    private func animateGhost(_ ghost: CATextLayer, config cfg: GhostConfig, fromProgress: CGFloat = 0) {
        let remaining = max(0.05, 1.0 - fromProgress)
        let duration = cfg.duration * TimeInterval(remaining)
        let startX = cfg.startX + (cfg.endX - cfg.startX) * fromProgress

        let position = CABasicAnimation(keyPath: "position.x")
        position.fromValue = startX
        position.toValue = cfg.endX
        position.duration = duration
        position.timingFunction = CAMediaTimingFunction(name: .linear)
        position.repeatCount = 1
        position.delegate = GhostAnimationProxy(view: self, ghost: ghost)
        ghost.add(position, forKey: "drift")

        // Fade in over the first 10% of the visible remainder, hold, then fade
        // out over the last 15%. Skip the lead-in if we're spawning the layer
        // already mid-drift so it doesn't pop.
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        if fromProgress > 0.1 {
            fade.values = [cfg.opacity, cfg.opacity, 0.0]
            fade.keyTimes = [0, 0.85, 1.0]
        } else {
            fade.values = [0.0, cfg.opacity, cfg.opacity, 0.0]
            fade.keyTimes = [0, 0.15, 0.85, 1.0]
        }
        fade.duration = duration
        fade.isRemovedOnCompletion = false
        fade.fillMode = .forwards
        ghost.add(fade, forKey: "fade")
    }

    fileprivate func ghostFinished(_ ghost: CATextLayer) {
        guard let slot = ghostLayers.firstIndex(of: ghost) else { return }
        let cfg = randomGhostConfig(slot: slot, width: bounds.width, height: bounds.height)
        populate(ghost, with: cfg)
        ghost.position = CGPoint(x: cfg.startX, y: cfg.y)
        animateGhost(ghost, config: cfg)
    }

    // MARK: - Rotation

    private func rotateEntry(force: Bool = false) {
        let now = Date()
        if !force && now.timeIntervalSince(lastEntryRotation) < entryInterval { return }
        lastEntryRotation = now

        if let selector {
            current = selector.randomEntry(excluding: current)
        }

        let fade = CATransition()
        fade.type = .fade
        fade.duration = 1.0
        for textLayer in [primaryLayer, secondaryLayer, tertiaryLayer] {
            textLayer.add(fade, forKey: "fade")
        }
        layoutForeground()
    }

    public override func animateOneFrame() {
        rotateEntry()
    }

    public override var hasConfigureSheet: Bool { false }
    public override var configureSheet: NSWindow? { nil }
}

/// Bridge keeps the `animateGhost` recycling logic on the view while letting
/// Core Animation invoke `animationDidStop` on a real `NSObject` subclass.
private final class GhostAnimationProxy: NSObject, CAAnimationDelegate {
    weak var view: CustomWordOfTheDayView?
    weak var ghost: CATextLayer?
    init(view: CustomWordOfTheDayView, ghost: CATextLayer) {
        self.view = view; self.ghost = ghost
    }
    func animationDidStop(_ anim: CAAnimation, finished flag: Bool) {
        guard flag, let view, let ghost else { return }
        view.ghostFinished(ghost)
    }
}
