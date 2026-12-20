import Cocoa
import ScreenCaptureKit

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
var mode = UserDefaults.standard.integer(forKey: "lookupMode")
func setNative(_ enabled: Bool) {
  let key = "com.apple.trackpad.forceClick" as CFString
  CFPreferencesSetValue(
    key, NSNumber(value: enabled), kCFPreferencesAnyApplication, kCFPreferencesCurrentUser,
    kCFPreferencesAnyHost)
  CFPreferencesSynchronize(
    kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
  DistributedNotificationCenter.default().postNotificationName(
    Notification.Name("com.apple.trackpad.settingsChanged"), object: nil, userInfo: nil,
    deliverImmediately: true)
}
signal(SIGPIPE, SIG_IGN)
var task: Process?
func capture(_ point: CGPoint, _ output: FileHandle) {
  guard preferences.canTryCapture else {
    logLine("Screen access unavailable")
    preferences.missing()
    try? output.close()
    return
  }
  let rect = CGRect(x: point.x - 620, y: point.y - 80, width: 1240, height: 160).intersection(
    NSScreen.screens.map {
      CGRect(
        x: $0.frame.minX, y: NSScreen.screens[0].frame.maxY - $0.frame.maxY, width: $0.frame.width,
        height: $0.frame.height)
    }.first(where: { $0.contains(point) }) ?? .zero)

  guard rect.contains(point) else {
    try? output.close()
    return
  }
  SCScreenshotManager.captureImage(in: rect) { image, error in
    if let error { logLine("capture failed: " + error.localizedDescription) }
    DispatchQueue.main.async { preferences.record(image != nil) }
    defer { try? output.close() }
    guard let image else { return }
    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil) else {
      return
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { return }
    do { try output.write(contentsOf: data as Data) } catch {
      logLine(error.localizedDescription)
      return
    }
    if debug { logLine("capture delivered") }
  }
}
func lookup(_ p: CGPoint) {
  guard mode != 1 else { return }
  if task?.isRunning == true { task?.terminate() }
  if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder" { return }
  logLine("Force Click")
  let child = Process()
  child.executableURL = worker
  child.arguments = [String(Double(p.x)), String(Double(p.y)), "--show", "--options"]
  if mode == 2 { child.arguments?.append("--both") }
  let input = Pipe()
  let reply = Pipe()
  child.standardInput = input
  child.standardOutput = reply
  child.terminationHandler = { child in if debug { logLine("exit \(child.terminationStatus)") } }
  do {
    let engine = Engine.current
    let endpoint = engine.endpoint
    let model = engine.model
    let remember = !UserDefaults.standard.bool(forKey: "disableHistory")
    try child.run()
    DispatchQueue.global().async {
      let options = Options(
        engine: engine, model: model,
        secret: engine.cloud ? Keys.get(engine, endpoint: endpoint) : "", endpoint: endpoint,
        remember: remember)
      do { try options.send(input.fileHandleForWriting) } catch {
        try? input.fileHandleForWriting.close()
        return
      }
      let response = reply.fileHandleForReading.availableData
      guard response.starts(with: Data("capture".utf8)) else {
        try? input.fileHandleForWriting.close()
        return
      }
      DispatchQueue.main.async {
        guard child.isRunning else {
          try? input.fileHandleForWriting.close()
          return
        }
        capture(p, input.fileHandleForWriting)
      }
    }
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
var dragUntil: TimeInterval = 0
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
          dragUntil = ProcessInfo.processInfo.systemUptime + 0.35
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
    guard let p = CGEvent(source: nil)?.location, now >= dragUntil else { return }
    let candidate = press
    press = nil
    if let candidate, candidate.accepts(p, at: now) {
      lookup(p)
      return
    }
    // The native lookup can consume the click before the pressure frame arrives.
    guard f >= 350 else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
      guard let end = CGEvent(source: nil)?.location, now >= dragUntil,
        hypot(end.x - p.x, end.y - p.y) <= 5
      else { return }
      lookup(p)
    }
  }
}
if CommandLine.arguments.contains("--replay") {
  guard let cursor = CGEvent(source: nil)?.location else { exit(1) }
  if !CommandLine.arguments.contains("--pressure-only") {
    press = Press(origin: cursor, time: ProcessInfo.processInfo.systemUptime)
  }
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
    if task?.isRunning == true { task?.terminate() }
    mode = sender.tag
    UserDefaults.standard.set(mode, forKey: "lookupMode")
    setNative(mode != 0)
    for option in sender.menu?.items ?? [] where option.action == sender.action {
      option.state = option === sender ? .on : .off
    }
  }
  @objc func stop() {
    if task?.isRunning == true { task?.terminate() }
    NSApp.terminate(nil)
  }
  lazy var book = makeHistory()
  @objc func history() {
    NSApp.activate(ignoringOtherApps: true)
    book.makeKeyAndOrderFront(nil)
  }
  @objc func settings() { preferences.show() }
}
// Accessory apps need an Edit menu for standard shortcuts in AppKit fields.
let mainMenu = NSMenu()
let editMenu = NSMenu(title: "编辑")
for (title, action, key) in [
  ("剪切", "cut:", "x"), ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
] {
  editMenu.addItem(withTitle: title, action: NSSelectorFromString(action), keyEquivalent: key)
}
mainMenu.addItem(withTitle: "编辑", action: nil, keyEquivalent: "").submenu = editMenu
app.mainMenu = mainMenu
let actions = MenuActions()
let menu = NSMenu()
menu.addItem(withTitle: "轻译   ·   单指重压查词", action: nil, keyEquivalent: "")
menu.addItem(withTitle: Engine.current.rawValue, action: nil, keyEquivalent: "")
menu.addItem(.separator())
for (index, title) in ["仅轻译 · QingYi only", "仅系统查询 · Native only", "同时显示 · Both"].enumerated() {
  let option = menu.addItem(
    withTitle: title, action: #selector(MenuActions.choose(_:)), keyEquivalent: "")
  option.tag = index
  option.target = actions
  option.state = index == mode ? .on : .off
}
menu.addItem(.separator())
let preferences = Preferences()
menu.addItem(withTitle: "单词本 · 查询历史…", action: #selector(MenuActions.history), keyEquivalent: "h")
  .target = actions
menu.addItem(withTitle: "设置…", action: #selector(MenuActions.settings), keyEquivalent: ",").target =
  actions
menu.addItem(withTitle: "退出轻译", action: #selector(MenuActions.stop), keyEquivalent: "").target =
  actions
let releases = menu.insertItem(
  withTitle: "版本与下载…", action: #selector(Preferences.releases), keyEquivalent: "",
  at: menu.numberOfItems - 1)
releases.target = preferences
for (selector, symbol) in [
  (#selector(MenuActions.history), "book.closed"), (#selector(MenuActions.settings), "gearshape"),
  (#selector(Preferences.releases), "arrow.down.circle"), (#selector(MenuActions.stop), "power"),
] {
  menu.items.first(where: { $0.action == selector })?.image = NSImage(
    systemSymbolName: symbol, accessibilityDescription: nil)
}
item.menu = menu
if !CommandLine.arguments.contains("--replay") {
  setNative(mode != 0)
  DispatchQueue.main.async {
    preferences.refresh()
    if !UserDefaults.standard.bool(forKey: "didSetup") {
      UserDefaults.standard.set(true, forKey: "didSetup")
      preferences.show(true)
    }
  }
  NotificationCenter.default.addObserver(
    forName: NSApplication.willTerminateNotification, object: nil, queue: .main
  ) { _ in if mode == 0 { setNative(true) } }
}
app.run()
