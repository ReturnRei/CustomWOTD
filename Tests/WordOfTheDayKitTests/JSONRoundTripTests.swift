import XCTest
@testable import WordOfTheDayKit

final class JSONRoundTripTests: XCTestCase {
    func testWriteAndReadRoundTrip() throws {
        let entries = [
            WordEntry(primary: "猫", secondary: "ねこ", tertiary: "cat"),
            WordEntry(primary: "犬", secondary: "いぬ", tertiary: "dog"),
        ]
        let file = JSONWordListFile(entries: entries)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("wotdtest-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        try file.write(to: url)
        let loaded = try JSONWordList(contentsOf: url)
        XCTAssertEqual(loaded.entries, entries)
    }
}
