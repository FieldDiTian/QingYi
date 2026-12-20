import Cocoa

let app = NSApplication.shared
let mask: CGEventMask = [1, 2, 6, 34].reduce(0) { $0 | (1 << $1) }
if let tap = CGEvent.tapCreate(
  tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: mask,
  callback: { _, type, event, _ in
    if type.rawValue != 6 || event.getDoubleValueField(.mouseEventPressure) > 0.6 {
      print(
        "CG", type.rawValue, event.getDoubleValueField(.mouseEventPressure),
        NSEvent(cgEvent: event)?.stage ?? -1)
      fflush(stdout)
    }
    return Unmanaged.passUnretained(event)
  }, userInfo: nil)
{
  CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
  print("tap", getpid())
  fflush(stdout)
  app.run()
} else {
  print("tap failed")
}
