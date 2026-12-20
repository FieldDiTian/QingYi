import AVFoundation
import Cocoa
import FoundationModels
import Translation

final class RoundedSurface: NSView {
  override var isOpaque: Bool { false }
  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    needsDisplay = true
  }
  override func draw(_ dirtyRect: NSRect) {
    let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 17, yRadius: 17)
    NSColor.windowBackgroundColor.setFill()
    path.fill()
    NSColor.separatorColor.setStroke()
    path.lineWidth = 1
    path.stroke()
  }
}
@MainActor
final class Card: NSObject {
  let panel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let stack = NSStackView()
  let voice = AVSpeechSynthesizer()
  var word = ""
  var monitors = [Any]()
  let width: CGFloat = 404
  var anchor = CGPoint.zero
  func label(
    _ s: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular, _ color: NSColor = .labelColor
  ) -> NSTextField {
    let l = NSTextField(wrappingLabelWithString: s)
    l.font = .systemFont(ofSize: size, weight: weight)
    l.textColor = color
    l.maximumNumberOfLines = 7
    l.lineBreakMode = .byWordWrapping
    l.cell?.wraps = true
    l.cell?.isScrollable = false
    l.preferredMaxLayoutWidth = width - 40
    return l
  }
  func add(_ l: NSTextField) {
    stack.addArrangedSubview(l)
    l.widthAnchor.constraint(equalToConstant: width - 40).isActive = true
  }
  func button(_ icon: String, _ tip: String, _ action: Selector) -> NSButton {
    let b = NSButton(
      image: NSImage(systemSymbolName: icon, accessibilityDescription: tip)!, target: self,
      action: action)
    b.isBordered = false
    b.toolTip = tip
    b.contentTintColor = .secondaryLabelColor
    b.widthAnchor.constraint(equalToConstant: 26).isActive = true
    return b
  }
  var entry: Entry?
  lazy var favorite = button("star", "收藏到单词本", #selector(saveWord))
  @objc func saveWord() {
    guard var e = entry else { return }
    e.starred = true
    do {
      try Notebook().save(e)
      favorite.image = NSImage(systemSymbolName: "star.fill", accessibilityDescription: "已收藏")
      favorite.contentTintColor = .systemOrange
      favorite.toolTip = "已收藏 · 在菜单栏单词本中管理"
    } catch {
      add(label("单词本写入失败，请检查可用空间。", 12))
      place()
    }
  }
  @objc func speak() {
    voice.stopSpeaking(at: .immediate)
    let u = AVSpeechUtterance(string: word)
    u.voice = AVSpeechSynthesisVoice(language: "en-US")
    voice.speak(u)
  }
  @objc func dictionary() {
    guard let term = word.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
      let url = URL(string: "dict://" + term)
    else { return }
    if NSWorkspace.shared.open(url) { close() }
  }
  @objc func close() { exit(0) }
  func place() {
    let f =
      NSScreen.screens.first(where: { $0.frame.contains(anchor) })?.visibleFrame
      ?? NSScreen.screens[0].visibleFrame
    let height = stack.fittingSize.height + 36
    let obstacle = CommandLine.arguments.contains("--both") ? nativeBounds(anchor, f) : nil
    panel.setFrame(
      position(anchor, CGSize(width: width, height: height), f, obstacle), display: true)
  }
  func show(_ selection: LookupPhrase, _ text: String, _ point: CGPoint) {
    let term = selection.term
    word = term
    anchor = CGPoint(x: point.x, y: NSScreen.screens[0].frame.maxY - point.y)
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
    panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
    let view = RoundedSurface()
    panel.contentView = view
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
      stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 18),
    ])
    let heading = label(term, 24, .semibold)
    heading.maximumNumberOfLines = 2
    heading.preferredMaxLayoutWidth = width - 180
    heading.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    heading.lineBreakMode = .byTruncatingTail
    favorite.isEnabled = false
    let header = NSStackView(views: [
      heading, NSView(), favorite, button("book", "系统词典 · Dictionary", #selector(dictionary)),
      button("speaker.wave.2", "朗读 · Listen", #selector(speak)),
      button("xmark.circle.fill", "关闭 · Close", #selector(close)),
    ])
    header.spacing = 6
    header.alignment = .centerY
    header.widthAnchor.constraint(equalToConstant: width - 40).isActive = true
    stack.addArrangedSubview(header)
    stack.setCustomSpacing(5, after: header)
    let meaning = label(
      "正在查词…", 19, .medium,
      NSColor(name: nil) {
        $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
          ? .systemTeal : NSColor(srgbRed: 0.0, green: 0.39, blue: 0.43, alpha: 1)
      })
    add(meaning)
    let line = NSBox()
    line.boxType = .separator
    line.widthAnchor.constraint(equalToConstant: width - 40).isActive = true
    stack.addArrangedSubview(line)
    let original = label(text, 15, .regular, .secondaryLabelColor)
    let rich = NSMutableAttributedString(attributedString: original.attributedStringValue)
    for range in selection.ranges
    where range.location != NSNotFound && NSMaxRange(range) <= rich.length {
      rich.addAttributes(
        [
          .foregroundColor: NSColor.labelColor,
          .backgroundColor: NSColor.systemTeal.withAlphaComponent(0.16),
          .font: NSFont.boldSystemFont(ofSize: 15),
        ],
        range: range)
    }
    original.attributedStringValue = rich
    add(original)
    stack.setCustomSpacing(7, after: original)
    let sentence = label("正在翻译…", 16)
    add(sentence)

    if term.range(of: "^[A-Z]{2,}$", options: .regularExpression) != nil {
      add(label("大写词可能是缩写，含义请结合原文确认。", 12, .regular, .secondaryLabelColor))
    }
    place()
    panel.orderFrontRegardless()
    if CommandLine.arguments.contains("--both") {
      for delay in [0.15, 0.45, 1.0] {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self.place() }
      }
    }
    if let m = NSEvent.addGlobalMonitorForEvents(
      matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel, .keyDown],
      handler: { e in if e.type != .keyDown || e.keyCode == 53 { exit(0) } })
    {
      monitors.append(m)
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(close), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    Task {
      func fallback(_ source: String) async -> String? {
        let session = TranslationSession(
          installedSource: Locale.Language(identifier: "en"),
          target: Locale.Language(identifier: "zh-Hans"))
        return try? await session.translate(source).targetText
      }
      var cn: String?
      var gloss: String?
      if options.engine.cloud {
        do {
          (gloss, cn) = try await Provider.translate(options, text, selection)
          sentence.stringValue = cn ?? ""
        } catch {
          meaning.stringValue = options.engine.rawValue + " 暂时无法翻译"
          sentence.stringValue = (error as? ProviderError)?.message ?? "请检查网络连接后重试。"
          place()
          return
        }
      } else {
        let available = options.engine == .intelligence && SystemLanguageModel.default.isAvailable
        cn = available ? try? await translateSentence(text) : nil
        if cn == nil { cn = await fallback(text) }
        sentence.stringValue = cn ?? "无法翻译整句，请检查本机语言包。"
        place()
        gloss = available ? try? await contextualize(text, selection, cn ?? "") : nil
        if gloss == nil { gloss = await fallback(term) }
      }
      if let gloss, let cn, !gloss.isEmpty, !cn.isEmpty {
        let e = Entry(word: term, meaning: gloss, example: text, translation: cn)
        entry = e
        favorite.isEnabled = true
        if options.remember {
          do { try Notebook().save(e) } catch { add(label("自动保存失败，请检查可用空间。", 12)) }
        }
      }
      meaning.stringValue = gloss ?? "暂时无法获取释义"
      if let gloss, let cn, let match = cn.range(of: gloss),
        cn.range(of: gloss, range: match.upperBound..<cn.endIndex) == nil
      {
        let translated = NSMutableAttributedString(attributedString: sentence.attributedStringValue)
        translated.addAttribute(
          .font, value: NSFont.boldSystemFont(ofSize: 16), range: NSRange(match, in: cn))
        sentence.attributedStringValue = translated
      }
      place()
    }
  }
}
