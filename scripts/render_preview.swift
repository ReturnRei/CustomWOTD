// Offscreen render harness — loads the built .saver bundle, instantiates
// its principal ScreenSaverView, ticks a few frames, and writes a PNG.
//
// Usage: scripts/render_preview.swift build/CustomWordOfTheDay.saver out.png
//
// This lets us verify rendering without activating the real screensaver and
// taking over the display.

import AppKit
import ScreenSaver

func die(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

let args = CommandLine.arguments
guard args.count == 3 else {
    die("usage: render_preview.swift <bundle.saver> <output.png>")
}

let bundleURL = URL(fileURLWithPath: args[1])
let outputURL = URL(fileURLWithPath: args[2])

guard let bundle = Bundle(url: bundleURL) else {
    die("could not load bundle at \(bundleURL.path)")
}
guard bundle.load() else {
    die("bundle.load() returned false — Info.plist or Mach-O is wrong")
}
guard let principal = bundle.principalClass as? ScreenSaverView.Type else {
    die("principalClass missing or not a ScreenSaverView subclass")
}

let size = NSSize(width: 1600, height: 1000)
guard let view = principal.init(frame: NSRect(origin: .zero, size: size), isPreview: false) else {
    die("view init returned nil")
}

view.frame = NSRect(origin: .zero, size: size)
view.layoutSubtreeIfNeeded()
view.startAnimation()
for _ in 0..<3 { view.animateOneFrame() }

// Force Core Animation to commit so the offscreen render sees text.
view.layer?.setNeedsDisplay()
view.layer?.displayIfNeeded()
CATransaction.flush()

guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
    die("could not allocate bitmap rep")
}
view.cacheDisplay(in: view.bounds, to: rep)

guard let png = rep.representation(using: .png, properties: [:]) else {
    die("PNG encoding failed")
}
try png.write(to: outputURL)
print("Wrote \(outputURL.path) (\(png.count) bytes)")
