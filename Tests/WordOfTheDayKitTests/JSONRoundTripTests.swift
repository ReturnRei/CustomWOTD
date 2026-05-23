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

    func testOptionalFieldsRoundTrip() throws {
        let entries = [
            WordEntry(primary: "mov x1, #16", tertiary: "moves 16 into x1"),
            WordEntry(primary: "ret", tertiary: "return"),
        ]
        let file = JSONWordListFile(entries: entries)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("wotdtest-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        try file.write(to: url)
        let loaded = try JSONWordList(contentsOf: url)
        XCTAssertEqual(loaded.entries, entries)
        XCTAssertNil(loaded.entries[0].secondary)
    }

    func testBackwardCompatibleWithLegacyJSON() throws {
        // Old generator wrote secondary/tertiary as required strings.
        // Loading that format should still work.
        let legacyJSON = #"""
        {
          "version": 1,
          "entries": [
            {"primary": "猫", "secondary": "ねこ", "tertiary": "cat"}
          ]
        }
        """#
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("wotd-legacy-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try legacyJSON.data(using: .utf8)!.write(to: url)

        let loaded = try JSONWordList(contentsOf: url)
        XCTAssertEqual(loaded.entries[0].secondary, "ねこ")
    }
}
