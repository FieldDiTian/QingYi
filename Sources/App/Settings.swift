import Cocoa
import ServiceManagement

final class Preferences: NSObject, NSWindowDelegate {
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 520, height: 498), styleMask: [.titled, .closable],
    backing: .buffered, defer: false)
  let accessibility = NSButton(title: "辅助功能…", target: nil, action: nil)
  let status = NSTextField(labelWithString: "")
  let action = NSButton(title: "", target: nil, action: nil)
  let picker = NSSegmentedControl(
    labels: ["仅叩文", "仅系统查询", "同时显示"], trackingMode: .selectOne, target: nil, action: nil)
  let defaults = UserDefaults.standard
  let key = "requestedCaptureOnce"
  let engine = NSPopUpButton()
  let model = NSComboBox()
  let endpoint = NSTextField()
  let secret = NSSecureTextField()
  let info = NSTextField(wrappingLabelWithString: "")
  let launchSwitch = NSSwitch()
  let loginSettings = NSButton(title: "在系统设置中允许…", target: nil, action: nil)
  let remember = NSButton(checkboxWithTitle: "自动保存查询记录和双语例句", target: nil, action: nil)
  let forget = NSButton(title: "删除密钥", target: nil, action: nil)
  var selected: Engine { Engine.allCases[engine.indexOfSelectedItem] }
  let tabs = NSSegmentedControl(
    labels: ["查词", "翻译引擎", "权限"], trackingMode: .selectOne, target: nil, action: nil)
  let pages = (0..<3).map { _ in NSView(frame: NSRect(x: 24, y: 72, width: 472, height: 292)) }
  let addressLabel = NSTextField(labelWithString: "接口地址")
  let modelLabel = NSTextField(labelWithString: "模型")
  let keyLabel = NSTextField(labelWithString: "API 密钥")
  let localNote = NSTextField(wrappingLabelWithString: "")
  @objc func changePage() {
    for (i, page) in pages.enumerated() { page.isHidden = i != tabs.selectedSegment }
  }
  @objc func releases() {
    NSWorkspace.shared.open(URL(string: "https://github.com/FieldDiTian/QingYi/releases/latest")!)
  }
  override init() {
    super.init()
    window.isReleasedWhenClosed = false
    window.delegate = self
    window.center()
    let root = window.contentView!
    var view = root
    func put(_ v: NSView, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
      v.frame = NSRect(x: x, y: y, width: w, height: h)
      view.addSubview(v)
    }
    func title(_ name: String, _ y: Int) {
      let l = NSTextField(labelWithString: name)
      l.font = .systemFont(ofSize: 15, weight: .semibold)
      put(l, 16, y, 420, 24)
    }
    func note(_ str: String, _ y: Int) {
      let l = NSTextField(wrappingLabelWithString: str)
      l.textColor = .secondaryLabelColor
      put(l, 16, y, 440, 48)
    }
    func separator(_ y: Int) {
      let line = NSBox()
      line.boxType = .separator
      put(line, 16, y, 440, 1)
    }
    let icon = NSImageView()
    icon.image = NSApp.applicationIconImage
    icon.imageScaling = .scaleProportionallyUpOrDown
    put(icon, 20, 423, 56, 56)
    let brand = NSTextField(labelWithString: "叩文")
    brand.font = .systemFont(ofSize: 21, weight: .bold)
    put(brand, 84, 448, 200, 28)
    let tagline = NSTextField(labelWithString: "Kouwen   ·   英译中")
    tagline.textColor = .secondaryLabelColor
    put(tagline, 84, 427, 240, 19)
    let version =
      Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    let link = NSButton(
      title: "v" + version + "   ·   查看新版 ↗", target: self, action: #selector(releases))
    link.isBordered = false
    link.contentTintColor = .secondaryLabelColor
    put(link, 330, 434, 166, 32)
    tabs.target = self
    tabs.action = #selector(changePage)
    tabs.segmentDistribution = .fillEqually
    tabs.selectedSegment = 0
    put(tabs, 22, 377, 476, 32)
    let box = NSBox(frame: NSRect(x: 24, y: 72, width: 472, height: 292))
    box.boxType = .custom
    box.cornerRadius = 16
    box.fillColor = .controlBackgroundColor
    box.borderColor = .separatorColor
    root.addSubview(box)
    pages.forEach { root.addSubview($0) }
    put(remember, 28, 21, 344, 32)
    let done = NSButton(title: "完成", target: self, action: #selector(finish))
    done.keyEquivalent = "\r"
    put(done, 398, 17, 102, 38)
    view = pages[0]
    title("单指用力点按", 248)
    picker.target = self
    picker.action = #selector(changeMode)
    picker.segmentDistribution = .fillEqually
    put(picker, 14, 204, 444, 34)
    note("在英文单词上用力点按即可查词，无需选中。选择同时显示时，叩文会尽量避开系统查询窗口。", 145)
    separator(144)
    title("单词本", 110)
    note("点翻译卡片上的星标收藏词条和双语例句。关闭自动保存后，只有手动收藏的词条会写入本机。", 61)
    separator(56)
    title("登录时启动叩文", 16)
    launchSwitch.setAccessibilityLabel("登录时启动叩文")
    launchSwitch.target = self
    launchSwitch.action = #selector(toggleLaunch)
    put(launchSwitch, 410, 14, 44, 28)
    loginSettings.target = self
    loginSettings.action = #selector(openLoginSettings)
    put(loginSettings, 212, 10, 188, 36)
    view = pages[1]
    title("翻译服务", 244)
    engine.addItems(withTitles: Engine.allCases.map { $0.rawValue })
    engine.target = self
    engine.action = #selector(engineChanged)
    put(engine, 115, 241, 342, 34)
    separator(227)
    endpoint.placeholderString = "https://example.com/v1"
    put(addressLabel, 16, 186, 98, 24)
    put(endpoint, 118, 184, 336, 28)
    model.isEditable = true
    model.placeholderString = "选择或输入模型 ID"
    put(modelLabel, 16, 146, 98, 24)
    put(model, 118, 144, 336, 28)
    put(keyLabel, 16, 106, 98, 24)
    put(secret, 118, 104, 232, 28)
    forget.target = self
    forget.action = #selector(removeKey)
    put(forget, 352, 100, 108, 36)
    info.textColor = .secondaryLabelColor
    put(info, 16, 10, 440, 78)
    localNote.stringValue = "查词时在本机处理，无需密钥。\n\n选择云端服务后，可以在这里设置模型和密钥。"
    localNote.textColor = .secondaryLabelColor
    put(localNote, 16, 54, 440, 76)
    view = pages[2]
    title("辅助功能", 243)
    accessibility.target = self
    accessibility.action = #selector(openAccess)
    put(accessibility, 281, 237, 177, 36)
    note("允许后，叩文可以直接读取指针下的文字，并在「仅叩文」模式下尝试关闭对应的系统查询窗口。", 178)
    separator(160)
    title("屏幕取词", 118)
    status.alignment = .right
    put(status, 206, 120, 248, 21)
    note("只有无法直接读取文字时，才会在指针附近截取小块画面。截图只用于本机识别，不保存或上传。", 64)
    action.target = self
    action.action = #selector(authorize)
    put(action, 8, 14, 185, 36)
    changePage()
    NotificationCenter.default.addObserver(
      self, selector: #selector(refresh), name: NSApplication.didBecomeActiveNotification,
      object: nil)
  }
  @objc func openLoginSettings() {
    SMAppService.openSystemSettingsLoginItems()
  }

  // Use the OS registration as the sole source of truth, including external changes.
  func refreshLogin() {
    let status = SMAppService.mainApp.status
    launchSwitch.state = status == .enabled ? .on : .off
    loginSettings.isHidden = status != .requiresApproval
  }

  @objc func toggleLaunch() {
    let service = SMAppService.mainApp
    let enable = launchSwitch.state == .on
    defer { refreshLogin() }
    do {
      if enable {
        if service.status == .requiresApproval {
          openLoginSettings()
        } else if service.status != .enabled {
          try service.register()
        }
      } else if service.status != .notRegistered {
        try service.unregister()
      }
    } catch {
      let alert = NSAlert()
      alert.messageText = "无法更改登录时启动设置"
      alert.informativeText = error.localizedDescription
      alert.addButton(withTitle: "打开系统设置")
      alert.addButton(withTitle: "关闭")
      alert.beginSheetModal(for: window) { response in
        if response == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
      }
    }
  }

  @objc func openAccess() {
    if !AXIsProcessTrusted() {
      _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }
    NSWorkspace.shared.open(
      URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
  }
  @objc func changeMode() {
    if let selection = menu.items.first(where: {
      $0.action == #selector(MenuActions.choose(_:)) && $0.tag == picker.selectedSegment
    }) {
      actions.choose(selection)
    }
  }
  @objc func engineChanged() {
    let e = selected
    endpoint.isHidden = e != .custom
    endpoint.stringValue = e.endpoint
    model.removeAllItems()
    model.addItems(withObjectValues: e.preset.1)
    addressLabel.isHidden = e != .custom
    keyLabel.isHidden = !e.cloud
    modelLabel.isHidden = !e.cloud
    localNote.isHidden = e.cloud
    let dy: CGFloat = e == .custom ? 0 : 40
    model.frame.origin.y = 144 + dy
    modelLabel.frame.origin.y = 146 + dy
    secret.frame.origin.y = 104 + dy
    keyLabel.frame.origin.y = 106 + dy
    forget.frame.origin.y = 100 + dy
    model.isHidden = !e.cloud
    secret.isHidden = !e.cloud
    forget.isHidden = !e.cloud
    model.stringValue = e.cloud ? e.model : ""
    secret.stringValue = ""
    info.frame.origin.y = e.cloud ? (e == .custom ? 10 : 50) : 136
    info.textColor = .secondaryLabelColor
    if e.cloud {
      secret.placeholderString =
        Keys.get(e, endpoint: e.endpoint).isEmpty ? "输入 API 密钥" : "已保存 · 留空沿用"
      info.stringValue =
        e == .custom
        ? "填写 Chat Completions 完整地址或基础地址、模型 ID 和密钥。本机地址可免密钥。查词将发送词条和原文，请确认地址可信。"
        : "可选或输入模型 ID。查词会将目标词和附近原文发送至 " + e.rawValue + "，可能产生 API 费用。密钥仅存于本机钥匙串。"
    } else {
      info.stringValue =
        e == .local ? "使用本机英中翻译语言包，分别翻译词条和原文。" : "在本机翻译整句并匹配语境释义。模型不可用时使用 Apple 翻译。"
    }
  }
  func warn(_ s: String) {
    tabs.selectedSegment = 1
    changePage()
    info.textColor = .systemRed
    info.stringValue = s
  }
  @objc func removeKey() {
    let a = NSAlert()
    a.messageText = "从钥匙串删除 " + selected.rawValue + " 密钥？"
    a.addButton(withTitle: "删除")
    a.addButton(withTitle: "取消")
    guard a.runModal() == .alertFirstButtonReturn else { return }
    guard Keys.set(selected, "") else {
      warn("无法删除密钥")
      return
    }
    if selected == Engine.current {
      defaults.removeObject(forKey: "engine")
      menu.items[1].title = Engine.current.rawValue
      engine.selectItem(at: 0)
    }
    engineChanged()
  }
  func windowWillClose(_ notification: Notification) { secret.stringValue = "" }
  @objc func finish() {
    let e = selected
    if e.cloud {
      let id = model.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
      let key = secret.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !id.isEmpty, !id.hasPrefix("sk-"), id.count < 200 else {
        warn("请填写正确的模型 ID。")
        return
      }
      var address = ""
      var loopback = false
      if e == .custom {
        guard let url = Engine.customURL(endpoint.stringValue) else {
          warn("请输入 HTTPS 地址，HTTP 仅可用于本机。地址不能包含密钥、查询参数或片段。")
          return
        }
        address = url.absoluteString
        loopback = ["localhost", "127.0.0.1", "[::1]"].contains(url.host ?? "")
      }
      if key.isEmpty {
        guard loopback || !Keys.get(e, endpoint: address).isEmpty else {
          warn("请先填写 API 密钥。")
          return
        }
      } else {
        guard key.utf8.count < 4096, key.utf8.allSatisfy({ $0 > 32 && $0 < 127 }),
          Keys.set(e, key, endpoint: address)
        else {
          warn("密钥格式有误或钥匙串无法写入。")
          return
        }
      }
      if e == .custom {
        if key.isEmpty && address != e.endpoint && !Keys.set(e, "") {
          warn("无法清除旧地址的密钥。")
          return
        }
        defaults.set(address, forKey: "customURL")
      }
      defaults.set(id, forKey: "model." + e.rawValue)
    }
    defaults.set(e.rawValue, forKey: "engine")
    defaults.set(remember.state != .on, forKey: "disableHistory")
    menu.items[1].title = e.rawValue
    window.close()
  }
  var canTryCapture: Bool { CGPreflightScreenCaptureAccess() }
  func record(_ success: Bool) {
    if !success && !canTryCapture { missing() }
  }
  @objc func refresh() {
    refreshLogin()
    accessibility.title = AXIsProcessTrusted() ? "辅助功能已允许" : "允许辅助功能…"
    let ok = canTryCapture
    if ok { defaults.removeObject(forKey: key) }
    status.stringValue = ok ? "已允许" : "未授权或需重新打开叩文"
    status.textColor = ok ? .systemGreen : .systemOrange
    action.title = ok ? "查看系统设置…" : (defaults.bool(forKey: key) ? "打开系统设置…" : "允许屏幕取词…")
    picker.selectedSegment = mode
    item.button?.toolTip = ok ? "叩文 · Force Click" : "叩文 · 请检查设置中的屏幕取词"
  }
  func show(_ welcome: Bool = false) {
    if !window.isVisible {
      tabs.selectedSegment = welcome ? 2 : 0
      changePage()
      engine.selectItem(at: Engine.allCases.firstIndex(of: Engine.current)!)
      engineChanged()
      remember.state = defaults.bool(forKey: "disableHistory") ? .off : .on
    }
    window.title = welcome ? "欢迎使用叩文" : "叩文设置"
    refresh()
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }
  func requestOnce() {
    guard !defaults.bool(forKey: key), !CGPreflightScreenCaptureAccess() else { return }
    defaults.set(true, forKey: key)
    _ = CGRequestScreenCaptureAccess()
    refresh()
  }
  @objc func authorize() {

    if !CGPreflightScreenCaptureAccess() && !defaults.bool(forKey: key) {
      requestOnce()
      return
    }
    NSWorkspace.shared.open(
      URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
  }
  func missing() {
    guard !defaults.bool(forKey: key) else { return }
    show()
    tabs.selectedSegment = 2
    changePage()
    requestOnce()
  }
}
