import Foundation

/// A triplet of strings shown together on the screensaver, one per "row".
///
/// Names are intentionally generic so the same model fits any
/// `(primary, secondary, tertiary)` shape:
///   * Japanese vocabulary — kanji / reading / meaning
///   * English vocabulary — headword / pronunciation / definition
///   * Code review prompts — title / summary / detail
///
/// `WordEntry` is `Codable` so it can travel through JSON for the bundled
/// wordlist or through any future network sync, and `Sendable` so it can be
/// shared across actors without copies.
public struct WordEntry: Codable, Equatable, Hashable, Sendable {
    public let primary: String
    public let secondary: String?
    public let tertiary: String?

    public init(primary: String, secondary: String? = nil, tertiary: String? = nil) {
        self.primary = primary
        self.secondary = secondary?.nilIfEmpty
        self.tertiary = tertiary?.nilIfEmpty
    }
}

private extension String {
    /// Treat blank strings as "no value" so a CSV cell of `""` lands as nil
    /// in the model rather than rendering an empty line in the UI.
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
