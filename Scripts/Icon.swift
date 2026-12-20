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
    func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
      NSColor(
        srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
        blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }
    func wash(_ path: NSBezierPath, _ stops: [NSColor], _ angle: CGFloat) {
      NSGradient(colors: stops)!.draw(in: path, angle: angle)
    }
    func shade(_ blur: CGFloat, _ dy: CGFloat, _ opacity: CGFloat) {
      let shadow = NSShadow()
      shadow.shadowBlurRadius = blur * factor
      shadow.shadowOffset = NSSize(width: 0, height: dy * factor)
      shadow.shadowColor = color(0x00162e, opacity)
      shadow.set()
    }
    let tile = NSBezierPath()
    tile.move(to: .init(x: 512, y: 100))
    for _ in 0..<4 {
      tile.curve(
        to: .init(x: 924, y: 512), controlPoint1: .init(x: 900, y: 100),
        controlPoint2: .init(x: 924, y: 124))
      var turn = AffineTransform()
      turn.translate(x: 512, y: 512)
      turn.rotate(byDegrees: -90)
      turn.translate(x: -512, y: -512)
      tile.transform(using: turn)
    }
    tile.close()
    NSGraphicsContext.saveGraphicsState()
    shade(20, -12, 0.32)
    color(0x0f415e).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    wash(tile, [color(0x12ad9e), color(0x03596b), color(0x0b253c)], -53)
    NSGraphicsContext.saveGraphicsState()
    tile.addClip()
    NSGradient(starting: color(0x65ffe0, 0.8), ending: color(0x38f6e1, 0))!.draw(
      fromCenter: .init(x: 290, y: 960), radius: 0, toCenter: .init(x: 290, y: 960), radius: 650,
      options: [])
    NSGradient(starting: color(0x287baa, 0.57), ending: color(0x3752ff, 0))!.draw(
      fromCenter: .init(x: 850, y: 110), radius: 0, toCenter: .init(x: 850, y: 110), radius: 550,
      options: [])
    color(0xffffff, 0.25).setStroke()
    tile.lineWidth = 9
    tile.stroke()
    NSGraphicsContext.restoreGraphicsState()

    // Bilingual mark above a pressure point on a foreshortened trackpad.
    func glyph(_ text: NSString, _ center: CGPoint, _ size: CGFloat, _ ink: NSColor) {
      let attrs: [NSAttributedString.Key: Any] = [
        .font:
          (NSFont(name: text == "A" ? "Georgia-Bold" : "STKaitiSC-Bold", size: size)
          ?? NSFont.systemFont(ofSize: size, weight: .semibold)), .foregroundColor: ink,
      ]
      let dim = text.size(withAttributes: attrs)
      text.draw(
        at: CGPoint(x: center.x - dim.width / 2, y: center.y - dim.height / 2),
        withAttributes: attrs)
    }
    NSGraphicsContext.saveGraphicsState()
    shade(14, -9, 0.22)
    glyph("A", CGPoint(x: 366, y: 681), 294, .white)
    glyph("文", CGPoint(x: 649, y: 673), 288, color(0xabfff1))
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.current!.cgContext.translateBy(x: 0, y: 21)
    let pad = NSBezierPath()
    pad.move(to: .init(x: 305, y: 425))
    pad.line(to: .init(x: 719, y: 425))
    pad.curve(
      to: .init(x: 763, y: 395), controlPoint1: .init(x: 743, y: 425),
      controlPoint2: .init(x: 754, y: 413))
    pad.line(to: .init(x: 816, y: 281))
    pad.curve(
      to: .init(x: 778, y: 228), controlPoint1: .init(x: 832, y: 247),
      controlPoint2: .init(x: 814, y: 228))
    pad.line(to: .init(x: 246, y: 228))
    pad.curve(
      to: .init(x: 208, y: 281), controlPoint1: .init(x: 210, y: 228),
      controlPoint2: .init(x: 192, y: 247))
    pad.line(to: .init(x: 261, y: 395))
    pad.curve(
      to: .init(x: 305, y: 425), controlPoint1: .init(x: 270, y: 413),
      controlPoint2: .init(x: 281, y: 425))
    pad.close()
    NSGraphicsContext.saveGraphicsState()
    shade(23, -19, 0.5)
    color(0x80b6d0).setFill()
    pad.fill()
    NSGraphicsContext.restoreGraphicsState()
    var shift = AffineTransform()
    shift.translate(x: 0, y: 17)
    pad.transform(using: shift)
    wash(pad, [color(0xb7dae9), color(0xffffff)], -84)
    color(0xffffff, 0.8).setStroke()
    pad.lineWidth = 5
    pad.stroke()
    let touch = CGPoint(x: 486, y: 350)
    for (w, h, alpha) in [(342.0, 124.0, 0.33), (198.0, 72.0, 0.95)] {
      let ripple = NSBezierPath(
        ovalIn: .init(x: touch.x - w / 2, y: touch.y - h / 2, width: w, height: h))
      color(0x028d94, alpha).setStroke()
      ripple.lineWidth = 19
      ripple.stroke()
    }
    let hand = NSBezierPath()
    hand.move(to: .init(x: 582, y: 149))
    hand.curve(
      to: .init(x: 508, y: 185), controlPoint1: .init(x: 558, y: 156),
      controlPoint2: .init(x: 530, y: 170))
    hand.line(to: .init(x: 423, y: 233))
    hand.curve(
      to: .init(x: 458, y: 279), controlPoint1: .init(x: 388, y: 256),
      controlPoint2: .init(x: 423, y: 296))
    hand.line(to: .init(x: 523, y: 258))
    hand.line(to: .init(x: 462, y: 338))
    hand.curve(
      to: .init(x: 511, y: 378), controlPoint1: .init(x: 434, y: 376),
      controlPoint2: .init(x: 483, y: 412))
    hand.line(to: .init(x: 565, y: 317))
    hand.curve(
      to: .init(x: 620, y: 324), controlPoint1: .init(x: 576, y: 334),
      controlPoint2: .init(x: 599, y: 342))
    hand.curve(
      to: .init(x: 673, y: 321), controlPoint1: .init(x: 635, y: 342),
      controlPoint2: .init(x: 658, y: 339))
    hand.curve(
      to: .init(x: 745, y: 244), controlPoint1: .init(x: 706, y: 334),
      controlPoint2: .init(x: 728, y: 278))
    hand.curve(
      to: .init(x: 739, y: 212), controlPoint1: .init(x: 752, y: 231),
      controlPoint2: .init(x: 750, y: 222))
    hand.line(to: .init(x: 645, y: 137))
    hand.curve(
      to: .init(x: 582, y: 149), controlPoint1: .init(x: 628, y: 124),
      controlPoint2: .init(x: 607, y: 140))
    hand.close()
    hand.lineJoinStyle = .round
    hand.lineWidth = 34
    NSGraphicsContext.saveGraphicsState()
    shade(13, -7, 0.35)
    color(0x06395a).setStroke()
    hand.stroke()
    NSGraphicsContext.restoreGraphicsState()
    wash(hand, [color(0xeafffc), color(0x8efae2), color(0x32d7cb)], -65)
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try image.representation(using: .png, properties: [:])!.write(
      to: out.appendingPathComponent(name))
  }
}
