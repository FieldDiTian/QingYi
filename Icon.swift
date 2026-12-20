import AppKit

// Generate all macOS icon sizes from the same vector artwork.
let out = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = size * scale
    let image = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    let factor = CGFloat(n) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: factor, y: factor)
    let tile = NSBezierPath(
      roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 188, yRadius: 188)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowBlurRadius = 28
    shadow.shadowOffset = NSSize(width: 0, height: -14)
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.26)
    shadow.set()
    NSColor.white.setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(
      starting: NSColor(srgbRed: 0.08, green: 0.79, blue: 0.71, alpha: 1),
      ending: NSColor(srgbRed: 0.015, green: 0.25, blue: 0.41, alpha: 1))!.draw(
        in: tile, angle: -60)
    let bubble = NSBezierPath(
      roundedRect: NSRect(x: 213, y: 336, width: 598, height: 430), xRadius: 127, yRadius: 127)
    bubble.move(to: NSPoint(x: 578, y: 349))
    bubble.line(to: NSPoint(x: 689, y: 246))
    bubble.line(to: NSPoint(x: 689, y: 349))
    bubble.close()
    NSColor.white.setFill()
    bubble.fill()
    let ink = NSColor(srgbRed: 0.01, green: 0.43, blue: 0.49, alpha: 1)
    let glyph = "译" as NSString
    let attrs: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: 332, weight: .bold), .foregroundColor: ink,
    ]
    let dims = glyph.size(withAttributes: attrs)
    glyph.draw(
      at: NSPoint(x: 512 - dims.width / 2, y: 554 - dims.height / 2), withAttributes: attrs)
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try image.representation(using: .png, properties: [:])!.write(
      to: out.appendingPathComponent(name))
  }
}
