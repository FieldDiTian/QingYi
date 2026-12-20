import Cocoa

let app = NSApplication.shared
let debug = CommandLine.arguments.contains("--diagnose")
func logLine(_ s: String) {
  print(s)
  fflush(stdout)
}
func fail(_ s: String) -> Never {
  logLine(s)
  exit(1)
}
let worker = Bundle.main.executableURL!.deletingLastPathComponent()
  .appendingPathComponent("worker")
var task: Process?
func lookup(_ p: CGPoint) {
  guard !UserDefaults.standard.bool(forKey: "nativeOnly") else { return }
  if task?.isRunning == true { task?.terminate() }
  if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder" { return }
  logLine("Force Click")
  let child = Process()
  child.executableURL = worker
  child.arguments = [String(Double(p.x)), String(Double(p.y)), "--show"]
  do {
    try child.run()
    task = child
  } catch { logLine(error.localizedDescription) }
}
struct Press {
  let origin: CGPoint
  let time: TimeInterval
  func accepts(_ point: CGPoint, at now: TimeInterval) -> Bool {
    now >= time && now - time <= 0.5 && hypot(point.x - origin.x, point.y - origin.y) <= 8
  }
}
struct ContactGate {
  var multi = false
  mutating func permits(_ count: Int32) -> Bool {
    if count == 0 { multi = false }
    if count > 1 { multi = true }
    return count == 1 && !multi
  }
}
if CommandLine.arguments.contains("--test") {
  var gate = ContactGate()
  for n: Int32 in [3, 2, 1, 0] { precondition(!gate.permits(n)) }
  precondition(gate.permits(1))
  let click = Press(origin: .zero, time: 1)
  precondition(click.accepts(.zero, at: 1.2))
  precondition(!click.accepts(.zero, at: 1.6))
  precondition(!click.accepts(CGPoint(x: 10, y: 0), at: 1.1))
  logLine("timing and movement passed")
  exit(0)
}
var press: Press?
let mask = CGEventMask((1 << 1) | (1 << 2) | (1 << 6))
var activeTap: CFMachPort?
guard
  let tap = CGEvent.tapCreate(
    tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
    eventsOfInterest: mask,
    callback: { _, type, event, _ in
      switch type {
      case .leftMouseDown:
        if debug {
          logLine(
            "down count=\(event.getIntegerValueField(.mouseEventClickState)) at \(event.location)")
        }
        press =
          event.getIntegerValueField(.mouseEventClickState) == 1
          ? Press(origin: event.location, time: ProcessInfo.processInfo.systemUptime) : nil
      case .leftMouseDragged:
        if press?.accepts(event.location, at: ProcessInfo.processInfo.systemUptime) != true {
          if debug { logLine("drag or timeout") }
          press = nil
        }
      case .leftMouseUp: press = nil
      case .tapDisabledByTimeout, .tapDisabledByUserInput:
        press = nil
        if let activeTap { CGEvent.tapEnable(tap: activeTap, enable: true) }
      default: break
      }
      return Unmanaged.passUnretained(event)
    }, userInfo: nil)
else {
  _ = CGRequestListenEventAccess()
  let alert = NSAlert()
  alert.messageText = "请允许输入监控后重新打开轻译"
  alert.informativeText =
    "Enable Input Monitoring in System Settings → Privacy & Security, then reopen QingYi."
  alert.runModal()
  exit(1)
}
activeTap = tap
CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)

// Private ABI, single contact only. See README for interface references.
typealias Ptr = UnsafeMutableRawPointer
typealias Frame = @convention(c) (Ptr?, Ptr?, Int32, Double, Int32) -> Void
guard
  let lib = dlopen(
    "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
else { fail("Framework unavailable") }
func symbol<T>(_ name: String, _ type: T.Type) -> T {
  guard let address = dlsym(lib, name) else { fail("Missing " + name) }
  return unsafeBitCast(address, to: type)
}
let create = symbol("MTDeviceCreateDefault", (@convention(c) () -> Ptr?).self)
let register = symbol("MTRegisterContactFrameCallback", (@convention(c) (Ptr, Frame) -> Void).self)
let start = symbol("MTDeviceStart", (@convention(c) (Ptr, Int32) -> Int32).self)
guard let device = create() else { fail("No default trackpad") }
let threshold: Float = 350
// Only accessed by the default device's frame callback.
var contactGate = ContactGate()
var peak: Float = 0
let frame: Frame = { _, raw, n, _, _ in
  guard contactGate.permits(n), let raw else {
    if debug && peak > 0 { logLine("peak \(peak)") }
    peak = 0
    return
  }
  let f = raw.loadUnaligned(fromByteOffset: 52, as: Float.self)
  guard f.isFinite, f >= 0, f < 10000 else { return }
  let previous = peak
  peak = max(f, peak)
  guard previous < threshold && f >= threshold else { return }
  let now = ProcessInfo.processInfo.systemUptime
  DispatchQueue.main.async {
    if debug {
      if let click = press {
        logLine(
          "pressure after \(now-click.time)s at \(String(describing:CGEvent(source:nil)?.location))"
        )
      } else {
        logLine("pressure without eligible click")
      }
    }
    guard let click = press, let p = CGEvent(source: nil)?.location, click.accepts(p, at: now)
    else { return }
    press = nil
    lookup(click.origin)
  }
}
if CommandLine.arguments.contains("--replay") {
  guard let cursor = CGEvent(source: nil)?.location else { exit(1) }
  press = Press(origin: cursor, time: ProcessInfo.processInfo.systemUptime)
  var sample = [Float](repeating: 0, count: 24)
  for pressure: Float in [121, 217, 928, 922] {
    sample[13] = pressure
    sample.withUnsafeMutableBytes { frame(nil, $0.baseAddress, 1, 0, 0) }
  }
  DispatchQueue.main.asyncAfter(deadline: .now() + 8) { exit(0) }
} else {
  register(device, frame)
  let status = start(device, 0)
  guard status == 0 else { fail("Trackpad failed: \(status)") }
}
logLine("Listening \(getpid())")
app.setActivationPolicy(.accessory)
let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
item.button?.image = NSImage(systemSymbolName: "character.bubble", accessibilityDescription: "轻译")
item.button?.toolTip = "轻译 · Force Click"
final class MenuActions: NSObject {
  @objc func choose(_ sender: NSMenuItem) {
    UserDefaults.standard.set(sender.tag == 1, forKey: "nativeOnly")
    for option in sender.menu?.items ?? [] where option.action == sender.action {
      option.state = option === sender ? .on : .off
    }
  }
  @objc func stop() {
    if task?.isRunning == true { task?.terminate() }
    NSApp.terminate(nil)
  }
  @objc func settings() {
    NSWorkspace.shared.open(
      URL(string: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension")!)
  }
}
let actions = MenuActions()
let menu = NSMenu()
menu.addItem(withTitle: "轻译   ·   单指重压查词", action: nil, keyEquivalent: "")
menu.addItem(withTitle: "本机英译中   ·   Local translation", action: nil, keyEquivalent: "")
menu.addItem(.separator())
for (index, title) in ["轻译优先 · QingYi first", "仅系统查询 · Native only"].enumerated() {
  let option = menu.addItem(
    withTitle: title, action: #selector(MenuActions.choose(_:)), keyEquivalent: "")
  option.tag = index
  option.target = actions
  option.state = (index == 1) == UserDefaults.standard.bool(forKey: "nativeOnly") ? .on : .off
}
menu.addItem(.separator())
menu.addItem(withTitle: "触控板设置…", action: #selector(MenuActions.settings), keyEquivalent: "")
  .target = actions
menu.addItem(withTitle: "退出轻译", action: #selector(MenuActions.stop), keyEquivalent: "").target =
  actions
item.menu = menu
app.run()
