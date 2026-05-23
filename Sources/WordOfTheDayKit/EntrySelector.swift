import Foundation

/// Strategies for picking which entry to show.
public enum EntrySelectionPolicy: Sendable {
    /// Same entry for the whole calendar day, deterministic.
    case daily
    /// New entry every `interval` seconds (uniform random, no immediate repeats when possible).
    case rotating(interval: TimeInterval)
}

/// Picks `WordEntry` values out of a `WordList` according to a policy.
/// Pure logic — no UI, no AppKit, safe to use on iOS.
public struct EntrySelector: Sendable {
    public let entries: [WordEntry]

    public init<L: WordList>(_ list: L) {
        self.entries = list.entries
    }

    public init(entries: [WordEntry]) {
        self.entries = entries
    }

    /// Entry of the day for `date`, stable across the day.
    /// Uses ordinal day-of-year so the rotation wraps cleanly each January 1st.
    public func entryOfDay(for date: Date = Date(), calendar: Calendar = .current) -> WordEntry? {
        guard !entries.isEmpty else { return nil }
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        return entries[(day - 1) % entries.count]
    }

    public func randomEntry(excluding: WordEntry? = nil) -> WordEntry? {
        guard !entries.isEmpty else { return nil }
        if entries.count == 1 { return entries[0] }
        var pick = entries.randomElement()!
        if let excluding {
            var attempts = 0
            while pick == excluding && attempts < 8 {
                pick = entries.randomElement()!
                attempts += 1
            }
        }
        return pick
    }
}
