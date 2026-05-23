# Vibe disclaimer

100% vibed

## Custom Word of the Day

A from-scratch macOS screensaver that shows a rotating triplet — primary, secondary, tertiary — pulled from a CSV you provide. Built to replace Apple's Word of the Day screensaver after the macOS 14+ migration moved it to the read-only Sealed System Volume as a code-signed ExtensionKit extension that no longer accepts third-party word lists.

> [!WARNING]
> This is a personal screensaver. The repo is public; never push private vocabulary lists upstream.

### What's in here

```
Sources/WordOfTheDayKit     # cross-platform core, Foundation only (works on iOS too)
Sources/WordOfTheDayCLI     # wotd-build: CSV → wordlist.json
Saver/                      # macOS .saver bundle (AppKit + ScreenSaver framework)
scripts/                    # build, import, install, offscreen-render helpers
Samples/                    # sample CSVs (Japanese + English)
Tests/                      # XCTest coverage on the core
```

The kit deliberately uses the names `primary` / `secondary` / `tertiary` instead of `kanji` / `kana` / `meaning`. Any triplet works:

| Use case                  | Primary       | Secondary       | Tertiary          |
| ------------------------- | ------------- | --------------- | ----------------- |
| Japanese vocabulary       | kanji         | reading         | meaning           |
| English vocabulary        | headword      | pronunciation   | definition        |
| Korean vocabulary         | hangul        | romanization    | meaning           |
| Code review prompts       | title         | summary         | detail            |

### Build & install

Requirements: Xcode 15+ (or matching Swift toolchain) on macOS 13 or later.

```
scripts/import_csv.sh Samples/sample.csv      # produces build/wordlist.json
scripts/build_saver.sh                         # produces build/CustomWordOfTheDay.saver
scripts/install.sh                             # copies the .saver into ~/Library/Screen Savers/
```

`scripts/install.sh` opens the Wallpaper / Screen Saver pane at the end — pick **Custom Word of the Day** from the list.

### Verify without taking over your screen

```
xcrun swift scripts/render_preview.swift build/CustomWordOfTheDay.saver /tmp/preview.png
xcrun swift scripts/render_grid.swift   build/CustomWordOfTheDay.saver /tmp/grid.png
```

These load the bundle, instantiate the `ScreenSaverView` subclass offscreen, tick a few frames, and write a PNG so you can eyeball the layout without activating the live screensaver.

### Port to iOS / other Apple platforms

The screensaver is macOS-only — that's a platform limitation, not a code limitation. `WordOfTheDayKit` has no AppKit / UIKit imports, so it compiles unchanged into an iOS target. To build an iOS app that shows the same content:

1. Add `WordOfTheDayKit` to your iOS project (the `Package.swift` already lists `.iOS(.v16)` as a supported platform).
2. Build your own SwiftUI / UIKit view that reads from `JSONWordList` or `CSVWordList` and renders with `EntrySelector`.

The boundary is intentional: the kit owns the data and selection logic, the platform owns the rendering.

### Tests

```
swift test
```

Covers CSV parsing (including quoted commas and `""` escapes), JSON round-trip, and day-of-year selection determinism.

### CSV format

Three columns, UTF-8, no header row required:

```
猫,ねこ,cat
書き初め,かきぞめ,"first calligraphy of the new year, traditionally Jan. 2"
```

Fields with commas, quotes, or newlines must be quoted; embed quotes by doubling them (`""`).

### How this differs from the original `wotd.py`

The previous approach modified Apple's bundled `Word of the Day.saver` plist in place. On macOS 14+ that bundle is no longer a `.saver` — it's an ExtensionKit `.appex` with Apple-only private entitlements (`com.apple.private.tcc.allow`, etc.), parked on the Sealed System Volume. Three independent locks make in-place editing impossible without booting to Recovery and disabling both SIP and Authenticated Root:

1. The SSV is mounted read-only and cryptographically sealed.
2. Even a cloned `.appex` won't launch because `amfid` rejects private Apple entitlements on non-Apple code.
3. The wallpaper picker only enumerates SSV-installed screensaver extensions.

Rewriting as a self-contained `.saver` bundle in `~/Library/Screen Savers/` sidesteps all three: legacy savers are still hosted by `legacyScreenSaver.appex`, run sandboxed, and need no SIP changes.
