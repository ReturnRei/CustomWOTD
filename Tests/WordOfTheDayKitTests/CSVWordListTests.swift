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

    func testAcceptsTwoColumnRowsAsTermAndDescription() throws {
        let raw = #"""
        "mov x1, #16",moves 16 into x1
        ret,return to caller
        """#
        let list = try CSVWordList(raw: raw)
        XCTAssertEqual(list.entries.count, 2)
        XCTAssertEqual(list.entries[0].primary, "mov x1, #16")
        XCTAssertNil(list.entries[0].secondary)
        XCTAssertEqual(list.entries[0].tertiary, "moves 16 into x1")
    }

    func testMixesTwoAndThreeColumnRows() throws {
        let raw = """
        a,b,c
        x,y
        """
        let list = try CSVWordList(raw: raw)
        XCTAssertEqual(list.entries.count, 2)
        XCTAssertEqual(list.entries[0].secondary, "b")
        XCTAssertNil(list.entries[1].secondary)
        XCTAssertEqual(list.entries[1].tertiary, "y")
    }

    func testRejectsSingleColumnRows() {
        XCTAssertThrowsError(try CSVWordList(raw: "only-one\n")) { error in
            guard let csvError = error as? CSVError, case .malformedRow = csvError else {
                return XCTFail("expected malformedRow, got \(error)")
            }
        }
    }

    func testBlankFieldsBecomeNil() throws {
        let raw = "primary,,tertiary\n"
        let list = try CSVWordList(raw: raw)
        XCTAssertNil(list.entries[0].secondary)
        XCTAssertEqual(list.entries[0].tertiary, "tertiary")
    }

    func testRejectsEmptyPrimary() {
        let raw = ",description\n"
        XCTAssertThrowsError(try CSVWordList(raw: raw)) { error in
            guard let csvError = error as? CSVError, case .malformedRow = csvError else {
                return XCTFail("expected malformedRow, got \(error)")
            }
        }
    }
}
