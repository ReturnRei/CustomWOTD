import Foundation

/// Anything that can hand back an ordered sequence of `WordEntry` values.
///
/// Conformance is intentionally trivial so any storage backend — CSV, JSON,
/// bundled plist, remote API, generated fixtures — can plug in behind the
/// same selection / rendering layer.
public protocol WordList: Sendable {
    var entries: [WordEntry] { get }
}

public struct InMemoryWordList: WordList {
    public let entries: [WordEntry]
    public init(_ entries: [WordEntry]) { self.entries = entries }
}
