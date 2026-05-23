import XCTest
@testable import WordOfTheDayKit

final class CSVWordListTests: XCTestCase {
    func testParsesSimpleTriplets() throws {
        let raw = """
        明けまして,あけまして,Happy new year
        書き初め,かきぞめ,First calligraphy
        """
        let list = try CSVWordList(raw: raw)
        XCTAssertEqual(list.entries.count, 2)
        XCTAssertEqual(list.entries[0].primary, "明けまして")
        XCTAssertEqual(list.entries[1].tertiary, "First calligraphy")
    }

    func testHandlesQuotedFieldsWithCommasAndQuotes() throws {
        let raw = #"""
        a,b,"contains, comma"
        "x","y","says ""hi"""
        """#
        let list = try CSVWordList(raw: raw)
        XCTAssertEqual(list.entries[0].tertiary, "contains, comma")
        XCTAssertEqual(list.entries[1].tertiary, #"says "hi""#)
    }

    func testRejectsWrongColumnCount() {
        let raw = "only,two"
        XCTAssertThrowsError(try CSVWordList(raw: raw)) { error in
            guard let csvError = error as? CSVError, case .malformedRow = csvError else {
                return XCTFail("expected malformedRow, got \(error)")
            }
        }
    }

    func testRejectsEmptyInput() {
        XCTAssertThrowsError(try CSVWordList(raw: "")) { error in
            guard let csvError = error as? CSVError, case .empty = csvError else {
                return XCTFail("expected empty, got \(error)")
            }
        }
    }

    func testSkipsBlankLines() throws {
        let raw = "\n\na,b,c\n\n"
        let list = try CSVWordList(raw: raw)
        XCTAssertEqual(list.entries.count, 1)
    }
}
