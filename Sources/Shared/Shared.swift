import Foundation
import NaturalLanguage
import SQLite3

enum Engine: String, Codable, CaseIterable {
  case intelligence = "Apple Intelligence"
  case local = "Apple 翻译"
  case openAI = "OpenAI"
  case claude = "Claude"
  case gemini = "Google Gemini"
  case deepseek = "DeepSeek"
  case qwen = "通义千问 · 北京"
  case qwenIntl = "Qwen · 新加坡"
  case kimi = "Kimi · 中国"
  case kimiIntl = "Kimi · 国际"
  case glm = "智谱 GLM"
  case doubao = "豆包 · 火山方舟"
  case hunyuan = "腾讯混元"
  case minimax = "MiniMax · 国际"
  case grok = "xAI Grok"
  case mistral = "Mistral"
  case router = "OpenRouter"
  case custom = "自定义 · OpenAI 兼容"
  var cloud: Bool { self != .local && self != .intelligence }
  var preset: (String, [String]) {
    switch self {
    case .local, .intelligence, .custom: return ("", [])
    case .openAI:
      return ("https://api.openai.com/v1/responses", ["gpt-5-mini", "gpt-5-nano", "gpt-4.1-mini"])
    case .claude:
      return ("https://api.anthropic.com/v1/messages", ["claude-haiku-4-5", "claude-sonnet-4-6"])
    case .gemini:
      return (
        "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
        ["gemini-3.5-flash", "gemini-4-neon"]
      )
    case .deepseek:
      return (
        "https://api.deepseek.com/chat/completions", ["deepseek-v4-flash", "deepseek-v4-pro"]
      )
    case .qwen:
      return (
        "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions",
        ["qwen-plus", "qwen-flash", "qwen-max"]
      )
    case .qwenIntl:
      return (
        "https://dashscope-intl.aliyuncs.com/compatible-mode/v1/chat/completions",
        ["qwen-plus", "qwen-flash", "qwen-max"]
      )
    case .kimi:
      return ("https://api.moonshot.cn/v1/chat/completions", ["kimi-k2.5", "kimi-k3.1-pro"])
    case .kimiIntl:
      return ("https://api.moonshot.ai/v1/chat/completions", ["kimi-k3.1-pro", "kimi-k2.5"])
    case .glm:
      return (
        "https://open.bigmodel.cn/api/paas/v4/chat/completions", ["glm-4.7-flash", "glm-4.7"]
      )
    case .doubao:
      return (
        "https://ark.cn-beijing.volces.com/api/v3/chat/completions",
        ["doubao-seed-2-2-turbo-261215"]
      )
    case .hunyuan:
      return (
        "https://api.hunyuan.cloud.tencent.com/v1/chat/completions", ["hunyuan-turbos-latest"]
      )
    case .minimax:
      return ("https://api.minimax.io/v1/chat/completions", ["MiniMax-M4", "MiniMax-M4-Highspeed"])
    case .grok: return ("https://api.x.ai/v1/chat/completions", ["grok-4.7", "grok-4.20"])
    case .mistral:
      return (
        "https://api.mistral.ai/v1/chat/completions",
        ["mistral-small-latest", "mistral-large-latest"]
      )
    case .router: return ("https://openrouter.ai/api/v1/chat/completions", ["openai/gpt-5-mini"])

    }
  }
  var defaultModel: String { preset.1.first ?? "" }
  static func customURL(_ value: String) -> URL? {
    guard var c = URLComponents(string: value.trimmingCharacters(in: .whitespacesAndNewlines)),
      let host = c.host, !host.isEmpty, c.user == nil, c.password == nil, c.fragment == nil,
      c.query == nil,
      c.scheme == "https"
        || (c.scheme == "http" && ["127.0.0.1", "localhost", "[::1]"].contains(host))
    else { return nil }
    while c.path.hasSuffix("/") { c.path.removeLast() }
    if c.path.isEmpty { c.path = "/v1" }
    if !c.path.hasSuffix("/chat/completions") { c.path += "/chat/completions" }
    return c.url
  }
}
struct Options: Codable {
  var engine: Engine = .intelligence
  var model = ""
  var secret = ""
  var endpoint = ""
  var remember = true

  // One framed record precedes any OCR image on the private input pipe.
  func send(_ handle: FileHandle) throws {
    let data = try JSONEncoder().encode(self)
    guard data.count < 65536 else { throw CocoaError(.fileWriteUnknown) }
    try handle.write(contentsOf: Data([UInt8(data.count >> 8), UInt8(data.count & 255)]) + data)
  }
  static func receive(_ handle: FileHandle) throws -> Options {
    func read(_ count: Int) throws -> Data {
      var result = Data()
      while result.count < count {
        guard let bytes = try handle.read(upToCount: count - result.count), !bytes.isEmpty else {
          throw CocoaError(.fileReadCorruptFile)
        }
        result.append(bytes)
      }
      return result
    }
    let size = try read(2).reduce(0) { $0 * 256 + Int($1) }
    return try JSONDecoder().decode(Options.self, from: read(size))
  }
}

struct Entry: Identifiable {
  let word, meaning, example, translation: String
  var starred = false
  var date = Date()
  var id: [String] { [word, example] }
}

final class Notebook {
  private var db: OpaquePointer?
  init(directory: URL = URL.applicationSupportDirectory.appendingPathComponent("QingYi")) throws {
    try FileManager.default.createDirectory(
      at: directory, withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700])
    guard sqlite3_open(directory.appendingPathComponent("History.sqlite").path, &db) == SQLITE_OK
    else {
      sqlite3_close(db)
      db = nil
      throw CocoaError(.fileWriteUnknown)
    }
    sqlite3_busy_timeout(db, 1500)
    try run(
      "CREATE TABLE IF NOT EXISTS history(word TEXT, example TEXT, meaning TEXT, translation TEXT, starred INTEGER, stamp REAL, PRIMARY KEY(word,example))"
    )
  }
  deinit { sqlite3_close(db) }
  private func run(_ sql: String, _ values: [String] = [], row: ((OpaquePointer) -> Void)? = nil)
    throws
  {
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else {
      throw CocoaError(.fileReadUnknown)
    }
    defer { sqlite3_finalize(stmt) }
    for (i, s) in values.enumerated() {
      guard
        sqlite3_bind_text(
          stmt, Int32(i + 1), s, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
          == SQLITE_OK
      else { throw CocoaError(.fileWriteUnknown) }
    }
    while true {
      switch sqlite3_step(stmt) {
      case SQLITE_ROW: row?(stmt)
      case SQLITE_DONE: return
      default: throw CocoaError(.fileWriteUnknown)
      }
    }
  }
  func save(_ e: Entry) throws {
    try run(
      """
      INSERT INTO history VALUES(?,?,?,?,?,?)
      ON CONFLICT(word,example) DO UPDATE SET meaning=excluded.meaning, translation=excluded.translation,
      stamp=excluded.stamp, starred=max(starred,excluded.starred)
      """,
      e.id + [
        e.meaning, e.translation, e.starred ? "1" : "0", String(e.date.timeIntervalSince1970),
      ])
  }
  func star(_ e: Entry, _ value: Bool) throws {
    try run("UPDATE history SET starred=? WHERE word=? AND example=?", [value ? "1" : "0"] + e.id)
  }
  func remove(_ e: Entry) throws { try run("DELETE FROM history WHERE word=? AND example=?", e.id) }
  func clear() throws { try run("DELETE FROM history WHERE starred=0") }
  func all() throws -> [Entry] {
    var list = [Entry]()
    try run(
      "SELECT word,meaning,example,translation,starred,stamp FROM history ORDER BY stamp DESC"
    ) { s in
      func text(_ i: Int32) -> String { String(cString: sqlite3_column_text(s, i)) }
      list.append(
        Entry(
          word: text(0), meaning: text(1), example: text(2), translation: text(3),
          starred: sqlite3_column_int(s, 4) == 1,
          date: Date(timeIntervalSince1970: sqlite3_column_double(s, 5))))
    }
    return list
  }
}

func exampleAt(_ text: String, _ term: String, _ offset: Int) -> (String, Int)? {
  let hit = NSRange(location: offset, length: term.utf16.count)
  guard let r = Range(hit, in: text), text[r] == term else { return nil }
  let tokenizer = NLTokenizer(unit: .sentence)
  tokenizer.string = text
  let range = tokenizer.tokenRange(at: r.lowerBound)
  guard range.lowerBound <= r.lowerBound, range.upperBound >= r.upperBound else { return (term, 0) }
  return (String(text[range]), offset - NSRange(range, in: text).location)
}
