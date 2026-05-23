// Render a 2x2 grid of the .saver showing four different entries, so we can
// eyeball that rotation + layout work across content lengths without touching
// the live screen.
//
// Usage: scripts/render_grid.swift <bundle.saver> <output.png>

import AppKit
import ScreenSaver

func die(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

let args = CommandLine.arguments
guard args.count == 3 else { die("usage: render_grid.swift <bundle.saver> <output.png>") }

let bundleURL = URL(fileURLWithPath: args[1])
let outputURL = URL(fileURLWithPath: args[2])

guard let bundle = Bundle(url: bundleURL), bundle.load(),
      let principal = bundle.principalClass as? ScreenSaverView.Type else {
    die("bundle did not load a ScreenSaverView principal class")
}

let cellSize = NSSize(width: 1200, height: 750)
let cols = 2
let rows = 2
let canvas = NSImage(size: NSSize(width: cellSize.width * CGFloat(cols),
                                  height: cellSize.height * CGFloat(rows)))
canvas.lockFocus()
NSColor.black.setFill()
NSRect(origin: .zero, size: canvas.size).fill()

for index in 0..<(rows * cols) {
    guard let view = principal.init(frame: NSRect(origin: .zero, size: cellSize),
                                    isPreview: false) else {
        die("init returned nil")
    }
    view.startAnimation()
    // Force several rotations so each cell shows a different entry.
    for _ in 0..<(index * 3 + 1) { view.animateOneFrame() }
    view.layoutSubtreeIfNeeded()
    view.layer?.setNeedsDisplay()
    view.layer?.displayIfNeeded()
    CATransaction.flush()
    guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
        die("rep alloc failed")
    }
    view.cacheDisplay(in: view.bounds, to: rep)
    let col = index % cols
    let row = index / cols
    let origin = NSPoint(x: CGFloat(col) * cellSize.width,
                         y: CGFloat(rows - 1 - row) * cellSize.height)
    NSImage(size: cellSize, flipped: false) { _ in
        rep.draw()
        return true
    }.draw(in: NSRect(origin: origin, size: cellSize))
}

canvas.unlockFocus()
guard let tiff = canvas.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else {
    die("png encode failed")
}
try png.write(to: outputURL)
print("Wrote \(outputURL.path)")
