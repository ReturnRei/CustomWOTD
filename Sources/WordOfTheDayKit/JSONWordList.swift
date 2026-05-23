import Foundation

/// On-disk JSON file format for a bundled wordlist. The screensaver bundle
/// ships a single `wordlist.json` produced by `wotd-build` from the user's
/// CSV; this is the boundary that lets the runtime stay language-agnostic.
public struct JSONWordListFile: Codable, Equatable, Sendable {
    public let version: Int
    public let entries: [WordEntry]

    public init(entries: [WordEntry], version: Int = 1) {
        self.version = version
        self.entries = entries
    }

    public func write(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(self)
        try data.write(to: url, options: .atomic)
    }

    public static func read(from url: URL) throws -> JSONWordListFile {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(JSONWordListFile.self, from: data)
    }
}

public struct JSONWordList: WordList {
    public let entries: [WordEntry]

    public init(contentsOf url: URL) throws {
        self.entries = try JSONWordListFile.read(from: url).entries
    }

    public init(_ file: JSONWordListFile) {
        self.entries = file.entries
    }
}
