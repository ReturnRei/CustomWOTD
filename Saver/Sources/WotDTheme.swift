import AppKit

/// Visual palette + typography knobs for the screensaver. Lets a single
/// renderer serve multiple language packs by swapping a theme value rather
/// than rewriting layout code.
struct WotDTheme: Sendable {
    let topColor: NSColor
    let bottomColor: NSColor
    let primaryColor: NSColor
    let secondaryColor: NSColor
    let tertiaryColor: NSColor
    let ghostColor: NSColor
    let primaryWeight: NSFont.Weight

    /// Matches Apple's Japanese WotD: pastel daytime sky, dark headword,
    /// white furigana / sense, faint ghost words drifting in the background.
    static let blueDay = WotDTheme(
        topColor: NSColor(displayP3Red: 0.74, green: 0.86, blue: 0.92, alpha: 1),
        bottomColor: NSColor(displayP3Red: 0.50, green: 0.72, blue: 0.85, alpha: 1),
        primaryColor: NSColor(displayP3Red: 0.16, green: 0.21, blue: 0.28, alpha: 1),
        secondaryColor: NSColor(white: 1.0, alpha: 0.96),
        tertiaryColor: NSColor(white: 1.0, alpha: 0.92),
        ghostColor: NSColor(displayP3Red: 0.45, green: 0.68, blue: 0.81, alpha: 0.35),
        primaryWeight: .bold
    )

    /// Dark variant for late-evening / OLED preferences.
    static let darkNight = WotDTheme(
        topColor: NSColor(displayP3Red: 0.07, green: 0.09, blue: 0.14, alpha: 1),
        bottomColor: NSColor(displayP3Red: 0.02, green: 0.03, blue: 0.06, alpha: 1),
        primaryColor: NSColor(white: 0.98, alpha: 1),
        secondaryColor: NSColor(white: 0.78, alpha: 1),
        tertiaryColor: NSColor(white: 0.62, alpha: 1),
        ghostColor: NSColor(white: 0.45, alpha: 0.25),
        primaryWeight: .semibold
    )
}
