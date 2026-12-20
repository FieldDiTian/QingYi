import AppKit

// Render the transparent master into all ten macOS icon representations.
let out = URL(fileURLWithPath: CommandLine.arguments[1])
let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
  .appendingPathComponent("../Sources/Resources/Kouwen.png")
guard let art = NSImage(contentsOf: source) else { fatalError("Missing Kouwen.png") }
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = size * scale
    let image = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    NSGraphicsContext.current!.imageInterpolation = .high
    let side = CGFloat(n)
    let inset = side * 0.045
    let shadow = NSShadow()
    shadow.shadowBlurRadius = side * 0.016
    shadow.shadowOffset = NSSize(width: 0, height: -side * 0.012)
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.26)
    shadow.set()
    art.draw(in: NSRect(x: 0, y: 0, width: side, height: side).insetBy(dx: inset, dy: inset))
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try image.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(name))
  }
}
