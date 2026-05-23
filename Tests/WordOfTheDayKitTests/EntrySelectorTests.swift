import XCTest
@testable import WordOfTheDayKit

final class EntrySelectorTests: XCTestCase {
    private let sample: [WordEntry] = (0..<5).map {
        WordEntry(primary: "p\($0)", secondary: "s\($0)", tertiary: "t\($0)")
    }

    func testEntryOfDayStableForSameDate() {
        let selector = EntrySelector(entries: sample)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 14))!
        XCTAssertEqual(selector.entryOfDay(for: date, calendar: calendar),
                       selector.entryOfDay(for: date, calendar: calendar))
    }

    func testEntryOfDayWrapsModuloEntryCount() {
        let selector = EntrySelector(entries: sample)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        // day-of-year 1 → index 0, day-of-year 6 → index 0 again (5 entries)
        let jan1 = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1))!
        let jan6 = calendar.date(from: DateComponents(year: 2026, month: 1, day: 6))!
        XCTAssertEqual(selector.entryOfDay(for: jan1, calendar: calendar)?.primary, "p0")
        XCTAssertEqual(selector.entryOfDay(for: jan6, calendar: calendar)?.primary, "p0")
    }

    func testRandomEntryWithSingleEntryReturnsIt() {
        let only = WordEntry(primary: "x", secondary: "y", tertiary: "z")
        let selector = EntrySelector(entries: [only])
        XCTAssertEqual(selector.randomEntry(excluding: only), only)
    }

    func testEmptySelectorReturnsNil() {
        let selector = EntrySelector(entries: [])
        XCTAssertNil(selector.entryOfDay())
        XCTAssertNil(selector.randomEntry())
    }
}
