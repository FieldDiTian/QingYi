import Cocoa
import Darwin
import ScreenCaptureKit
import Vision

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let card = MainActor.assumeIsolated { Card() }
var complete = false
func present(_ result: String) {
  if !args.contains("--show") {
    emit(result)
    exit(0)
  }
  let fields = String(result.dropFirst(result.hasPrefix("AX ") ? 3 : 4)).components(
    separatedBy: " | ")
  guard fields.count >= 2, fields[0].rangeOfCharacter(from: .letters) != nil else { exit(0) }
  let term = fields[0]
  let context = fields.dropFirst().joined(separator: " | ")
  DispatchQueue.main.async {
    guard !complete else { return }
    complete = true
    card.show(term, context, point)
  }
}
let args = CommandLine.arguments
func emit(_ s: String) {
  print(s)
  fflush(stdout)
}
func attr(_ e: AXUIElement, _ name: String, _ p: CFTypeRef? = nil) -> CFTypeRef? {
  var v: CFTypeRef?
  if let p {
    AXUIElementCopyParameterizedAttributeValue(e, name as CFString, p, &v)
  } else {
    AXUIElementCopyAttributeValue(e, name as CFString, &v)
  }
  return v
}
func value(_ r: CFRange) -> AXValue {
  var r = r
  return AXValueCreate(.cfRange, &r)!
}
func lookup(_ point: CGPoint) -> String {
  var elem: AXUIElement?
  let system = AXUIElementCreateSystemWide()
  AXUIElementSetMessagingTimeout(system, 0.3)
  let err = AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &elem)
  guard var e = elem else { return "miss \(err.rawValue)" }
  var p = point
  let pos = AXValueCreate(.cgPoint, &p)!
  var roles = [String]()
  for _ in 0..<7 {
    if attr(e, "AXSubrole") as? String == "AXSecureTextField" { exit(0) }
    roles.append(attr(e, "AXRole") as? String ?? "?")
    if let v = attr(e, "AXRangeForPosition", pos), CFGetTypeID(v) == AXValueGetTypeID() {
      var r = CFRange()
      if AXValueGetValue(v as! AXValue, .cfRange, &r), r.location >= 0 {
        let start = max(0, r.location - 160)
        let end = min((attr(e, "AXNumberOfCharacters") as? Int) ?? Int.max, r.location + 161)
        if end > r.location,
          let s = attr(e, "AXStringForRange", value(CFRange(location: start, length: end - start)))
            as? String
        {
          let ns = s as NSString
          let i = r.location - start
          if i < ns.length {
            let word = NSAttributedString(string: s).doubleClick(at: i)
            if word.length > 0,
              let b = attr(
                e, "AXBoundsForRange",
                value(CFRange(location: start + word.location, length: word.length))),
              CFGetTypeID(b) == AXValueGetTypeID()
            {
              var rect = CGRect.zero
              guard AXValueGetValue(b as! AXValue, .cgRect, &rect), rect.contains(point) else {
                return ""
              }
              return "AX \(ns.substring(with:word)) | \(s.replacingOccurrences(of:"\n",with:" "))"
            }
          }
        }
      }
    }
    guard let parent = attr(e, "AXParent"), CFGetTypeID(parent) == AXUIElementGetTypeID() else {
      break
    }
    e = parent as! AXUIElement
  }
  return roles.joined(separator: "/")
}
let point = CGPoint(x: Double(args[1])!, y: Double(args[2])!)
let result = lookup(point)
if result.hasPrefix("AX ") {
  present(result)
  app.run()
  exit(0)
}
guard CGPreflightScreenCaptureAccess() else {
  emit("No screen access")
  exit(1)
}
let rect = CGRect(x: point.x - 620, y: point.y - 80, width: 1240, height: 160).intersection(
  NSScreen.screens.map {
    CGRect(
      x: $0.frame.minX, y: NSScreen.screens[0].frame.maxY - $0.frame.maxY, width: $0.frame.width,
      height: $0.frame.height)
  }.first(where: { $0.contains(point) }) ?? .zero)
guard rect.contains(point) else { exit(1) }
SCScreenshotManager.captureImage(in: rect) { im, error in
  guard let im else {
    emit("capture failed")
    exit(1)
  }
  let req = VNRecognizeTextRequest()
  req.recognitionLevel = .fast
  try? VNImageRequestHandler(cgImage: im).perform([req])
  let p = CGPoint(x: (point.x - rect.minX) / rect.width, y: 1 - (point.y - rect.minY) / rect.height)
  var hit: String?
  for obs in req.results ?? [] {
    guard let c = obs.topCandidates(1).first else { continue }
    c.string.enumerateSubstrings(in: c.string.startIndex..<c.string.endIndex, options: .byWords) {
      word, r, _, _ in
      if let b = try? c.boundingBox(for: r), b.boundingBox.contains(p) {
        hit = "OCR \(word!) | \(c.string)"
      }
    }
  }
  if let hit {
    present(hit)
    return
  }
  emit("miss")
  exit(1)
}
DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
  if complete { return }
  emit("timeout")
  exit(1)
}
app.run()
