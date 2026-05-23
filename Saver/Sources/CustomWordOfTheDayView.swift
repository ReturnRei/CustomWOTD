import AppKit
import CoreText
import ScreenSaver

/// `ScreenSaverView` subclass that renders triplets out of the bundled
/// `wordlist.json`. The screensaver itself is dumb on purpose — all the
/// language-neutral logic lives in `WordOfTheDayKit`.
@objc(CustomWordOfTheDayView)
public final class CustomWordOfTheDayView: ScreenSaverView {

    // MARK: - State

    private let selector: EntrySelector?
    private let loadError: String?
    private var currentEntry: WordEntry?
    private let rotation: TimeInterval = 8
    private var lastRotation: Date = .distantPast

    // MARK: - Layers

    private let backgroundLayer = CAGradientLayer()
    private let primaryLayer = CATextLayer()
    private let secondaryLayer = CATextLayer()
    private let tertiaryLayer = CATextLayer()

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
        layer?.backgroundColor = NSColor.black.cgColor

        setupLayers()
        rotate(force: true)

        animationTimeInterval = 1.0 / 30.0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) not supported for screensaver bundles")
    }

    // MARK: - Layer setup

    private func setupLayers() {
        guard let root = layer else { return }

        backgroundLayer.frame = bounds
        backgroundLayer.colors = [
            NSColor(displayP3Red: 0.07, green: 0.08, blue: 0.11, alpha: 1).cgColor,
            NSColor(displayP3Red: 0.02, green: 0.02, blue: 0.04, alpha: 1).cgColor,
        ]
        backgroundLayer.startPoint = CGPoint(x: 0.5, y: 1.0)
        backgroundLayer.endPoint = CGPoint(x: 0.5, y: 0.0)
        root.addSublayer(backgroundLayer)

        let scale = NSScreen.main?.backingScaleFactor ?? 2
        for textLayer in [primaryLayer, secondaryLayer, tertiaryLayer] {
            textLayer.contentsScale = scale
            textLayer.alignmentMode = .center
            textLayer.isWrapped = true
            textLayer.foregroundColor = NSColor.white.cgColor
            textLayer.truncationMode = .end
            root.addSublayer(textLayer)
        }
        secondaryLayer.foregroundColor = NSColor(white: 0.78, alpha: 1).cgColor
        tertiaryLayer.foregroundColor = NSColor(white: 0.62, alpha: 1).cgColor
    }

    // MARK: - Layout

    public override func layout() {
        super.layout()
        backgroundLayer.frame = bounds
        layoutText()
    }

    public override func resize(withOldSuperviewSize oldSize: NSSize) {
        super.resize(withOldSuperviewSize: oldSize)
        backgroundLayer.frame = bounds
        layoutText()
    }

    private func layoutText() {
        guard bounds.width > 0 && bounds.height > 0 else { return }

        let primary: String
        let secondary: String
        let tertiary: String
        if let entry = currentEntry {
            primary = entry.primary
            secondary = entry.secondary
            tertiary = entry.tertiary
        } else if let loadError {
            primary = "Custom WotD"
            secondary = "no wordlist"
            tertiary = loadError
        } else {
            primary = "Custom WotD"
            secondary = "loading…"
            tertiary = ""
        }

        // Sizing scales with the short side so the layout reads well in both
        // preview tile and full-screen contexts. The ratios were chosen to
        // mirror Apple's WotD proportions (~headword 18%, secondary 6%,
        // sense 4.5% of view height) without copying exact metrics.
        let h = bounds.height
        let primaryPt = max(28, h * 0.18)
        let secondaryPt = max(14, h * 0.055)
        let tertiaryPt = max(12, h * 0.038)

        primaryLayer.font = roundedFont(size: primaryPt, weight: .semibold)
        primaryLayer.fontSize = primaryPt
        secondaryLayer.font = roundedFont(size: secondaryPt, weight: .regular)
        secondaryLayer.fontSize = secondaryPt
        tertiaryLayer.font = roundedFont(size: tertiaryPt, weight: .light)
        tertiaryLayer.fontSize = tertiaryPt

        primaryLayer.string = primary
        secondaryLayer.string = secondary
        tertiaryLayer.string = tertiary

        let sideMargin = bounds.width * 0.08
        let textWidth = bounds.width - 2 * sideMargin
        let primaryHeight = primaryPt * 1.25
        let secondaryHeight = secondaryPt * 1.4
        let tertiaryHeight = tertiaryPt * 1.6 * 3
        let gap = h * 0.025

        let block = primaryHeight + gap + secondaryHeight + gap + tertiaryHeight
        let top = (bounds.height + block) / 2

        primaryLayer.frame = CGRect(x: sideMargin, y: top - primaryHeight,
                                    width: textWidth, height: primaryHeight)
        secondaryLayer.frame = CGRect(x: sideMargin, y: top - primaryHeight - gap - secondaryHeight,
                                      width: textWidth, height: secondaryHeight)
        tertiaryLayer.frame = CGRect(x: sideMargin, y: top - primaryHeight - gap - secondaryHeight - gap - tertiaryHeight,
                                     width: textWidth, height: tertiaryHeight)
    }

    private func roundedFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        if let descriptor = NSFont.systemFont(ofSize: size, weight: weight)
            .fontDescriptor.withDesign(.rounded) {
            return NSFont(descriptor: descriptor, size: size)
                ?? NSFont.systemFont(ofSize: size, weight: weight)
        }
        return NSFont.systemFont(ofSize: size, weight: weight)
    }

    // MARK: - Rotation

    private func rotate(force: Bool = false) {
        let now = Date()
        if !force && now.timeIntervalSince(lastRotation) < rotation { return }
        lastRotation = now
        if let selector {
            currentEntry = selector.randomEntry(excluding: currentEntry)
        }
        // Fade transition so consecutive entries don't snap.
        let fade = CATransition()
        fade.type = .fade
        fade.duration = 0.6
        for textLayer in [primaryLayer, secondaryLayer, tertiaryLayer] {
            textLayer.add(fade, forKey: "fade")
        }
        layoutText()
    }

    public override func animateOneFrame() {
        rotate()
    }

    public override var hasConfigureSheet: Bool { false }
    public override var configureSheet: NSWindow? { nil }
}
