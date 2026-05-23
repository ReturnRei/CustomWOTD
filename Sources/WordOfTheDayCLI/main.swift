import Foundation
import WordOfTheDayKit

func usage() -> Never {
    let name = (CommandLine.arguments.first as NSString?)?.lastPathComponent ?? "wotd-build"
    FileHandle.standardError.write(Data("""
        usage: \(name) <input.csv> <output.json>

        Reads a 3-column CSV (primary, secondary, tertiary) and writes a
        wordlist.json the screensaver bundle can load at runtime.

        """.utf8))
    exit(2)
}

let args = CommandLine.arguments
guard args.count == 3 else { usage() }

let inputURL = URL(fileURLWithPath: args[1])
let outputURL = URL(fileURLWithPath: args[2])

do {
    let list = try CSVWordList(contentsOf: inputURL)
    let file = JSONWordListFile(entries: list.entries)
    try file.write(to: outputURL)
    print("Wrote \(list.entries.count) entries → \(outputURL.path)")
} catch {
    FileHandle.standardError.write(Data("error: \(error)\n".utf8))
    exit(1)
}
