import Cocoa

// AppKit can host a Look Up popover inside the document application.
enum NativeLookup {
  static func read(_ a: AXUIElement, _ k: String) -> CFTypeRef? {
    var v: CFTypeRef?
    AXUIElementCopyAttributeValue(a, k as CFString, &v)
    return v
  }
  static func matches(_ node: AXUIElement, _ term: String, _ depth: Int = 0) -> Bool {
    guard depth <= 7 else { return false }
    if read(node, "AXRole") as? String == "AXWebArea",
      let label = read(node, "AXDescription") as? String,
      label.localizedCaseInsensitiveCompare(term) == .orderedSame
    {
      return true
    }
    return (read(node, "AXChildren") as? [AXUIElement] ?? []).prefix(6).contains {
      matches($0, term, depth + 1)
    }
  }
  static func dismiss(_ point: CGPoint, _ term: String) -> Bool {
    guard AXIsProcessTrusted(), let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
    else { return false }
    let windows =
      CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0)
      as? [[String: Any]] ?? []
    for w in windows {
      guard w[kCGWindowOwnerPID as String] as? pid_t == pid,
        let data = w[kCGWindowBounds as String] as? NSDictionary,
        let r = CGRect(dictionaryRepresentation: data),
        (260...650).contains(r.width), r.height > 90,
        abs(r.midX - point.x) < r.width / 2 + 20,
        min(abs(r.minY - point.y), abs(r.maxY - point.y)) < 50
      else { continue }
      var element: AXUIElement?
      let y = point.y < r.midY ? r.minY + 70 : r.maxY - 70
      AXUIElementCopyElementAtPosition(
        AXUIElementCreateSystemWide(), Float(r.midX), Float(y), &element)
      for _ in 0..<12 {
        guard let a = element else { break }
        if read(a, "AXRole") as? String == "AXPopover" {
          var owner: pid_t = 0
          AXUIElementGetPid(a, &owner)
          guard owner == pid, matches(a, term) else { break }
          return AXUIElementPerformAction(a, "AXCancel" as CFString) == .success
        }
        guard let parent = read(a, "AXParent"), CFGetTypeID(parent) == AXUIElementGetTypeID() else {
          break
        }
        element = (parent as! AXUIElement)
      }
    }
    return false
  }
}
