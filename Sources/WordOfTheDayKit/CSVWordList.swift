import Foundation

public enum CSVError: Error, CustomStringConvertible, Equatable {
    case fileNotFound(URL)
    case malformedRow(line: Int, content: String)
    case empty(URL)

    public var description: String {
        switch self {
        case .fileNotFound(let url):
            return "CSV file not found at \(url.path)"
        case .malformedRow(let line, let content):
            return "Row \(line) is not a 3-column triplet: \(content)"
        case .empty(let url):
            return "CSV at \(url.path) contained no usable rows"
        }
    }
}

/// Loads a 3-column CSV into a `WordList`. The reader supports quoted fields
/// containing commas, embedded newlines, and doubled `""` escapes — i.e. the
/// common RFC-4180 subset.
public struct CSVWordList: WordList {
    public let entries: [WordEntry]

    public init(contentsOf url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw CSVError.fileNotFound(url)
        }
        let raw = try String(contentsOf: url, encoding: .utf8)
        try self.init(raw: raw, source: url)
    }

    public init(raw: String, source: URL? = nil) throws {
        var rows: [WordEntry] = []
        for (index, record) in CSVWordList.records(in: raw).enumerated() {
            if record.allSatisfy({ $0.isEmpty }) { continue }
            guard record.count == 3 else {
                throw CSVError.malformedRow(line: index + 1, content: record.joined(separator: ","))
            }
            rows.append(WordEntry(
                primary: record[0],
                secondary: record[1],
                tertiary: record[2]
            ))
        }
        guard !rows.isEmpty else {
            throw CSVError.empty(source ?? URL(fileURLWithPath: "<memory>"))
        }
        self.entries = rows
    }

    static func records(in input: String) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var inQuotes = false
        var i = input.startIndex

        while i < input.endIndex {
            let ch = input[i]
            if inQuotes {
                if ch == "\"" {
                    let next = input.index(after: i)
                    if next < input.endIndex, input[next] == "\"" {
                        field.append("\"")
                        i = next
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(ch)
                }
            } else {
                switch ch {
                case "\"":
                    inQuotes = true
                case ",":
                    record.append(field); field = ""
                case "\n":
                    record.append(field); field = ""
                    records.append(record); record = []
                case "\r":
                    break
                default:
                    field.append(ch)
                }
            }
            i = input.index(after: i)
        }
        if !field.isEmpty || !record.isEmpty {
            record.append(field)
            records.append(record)
        }
        return records
    }
}
