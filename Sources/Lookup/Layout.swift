import Cocoa

func position(_ point: CGPoint, _ size: CGSize, _ screen: CGRect, _ obstacle: CGRect?) -> CGRect {
  let f = screen.insetBy(dx: 8, dy: 8)
  let w = size.width
  let h = size.height
  func box(_ x: CGFloat, _ y: CGFloat) -> CGRect {
    CGRect(
      x: max(f.minX, min(x, f.maxX - w)), y: max(f.minY, min(y, f.maxY - h)), width: w, height: h)
  }
  let normal = box(point.x - w / 2, point.y - h - 19 >= f.minY ? point.y - h - 19 : point.y + 20)
  guard let r = obstacle else { return normal }
  let gap: CGFloat = 14
  let choices = [
    box(r.maxX + gap, r.midY - h / 2), box(r.minX - gap - w, r.midY - h / 2),
    box(r.midX - w / 2, r.maxY + gap), box(r.midX - w / 2, r.minY - gap - h),
  ]
  let padded = r.insetBy(dx: -10, dy: -10)
  if let fit = choices.first(where: { !$0.intersects(padded) }) { return fit }
  return choices.min { a, b in
    let x = a.intersection(padded)
    let y = b.intersection(padded)
    return x.width * x.height < y.width * y.height
  }!
}
func nativeBounds(_ anchor: CGPoint, _ screen: CGRect) -> CGRect {
  let windows =
    CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0)
    as? [[String: Any]] ?? []
  for row in windows {
    guard let name = row[kCGWindowOwnerName as String] as? String,
      name.localizedCaseInsensitiveContains("lookup") || name.contains("查询"),
      let data = row[kCGWindowBounds as String] as? NSDictionary,
      let r = CGRect(dictionaryRepresentation: data), r.width > 140, r.height > 55
    else { continue }
    let frame = CGRect(
      x: r.minX, y: NSScreen.screens[0].frame.maxY - r.maxY, width: r.width, height: r.height)
    if frame.intersects(screen), frame.insetBy(dx: -100, dy: -100).contains(anchor) { return frame }
  }
  let w = min(500, screen.width)
  return CGRect(
    x: min(max(anchor.x - w / 2, screen.minX), screen.maxX - w), y: anchor.y - 240, width: w,
    height: 480)
}
