import Foundation
import Security

enum Keys {
  static func query(_ e: Engine) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "local.ditian.QingYi.api", kSecAttrAccount as String: e.rawValue,
    ]
  }
  static func get(_ e: Engine, endpoint: String = "") -> String {
    var q = query(e)
    q[kSecReturnData as String] = true
    var result: CFTypeRef?
    guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess,
      let data = result as? Data
    else { return "" }
    let value = String(decoding: data, as: UTF8.self)
    if e != .custom { return value }
    let prefix = endpoint + "\n"
    return value.hasPrefix(prefix) ? String(value.dropFirst(prefix.count)) : ""
  }
  static func set(_ e: Engine, _ value: String, endpoint: String = "") -> Bool {
    let q = query(e)
    if value.isEmpty {
      let status = SecItemDelete(q as CFDictionary)
      return status == errSecSuccess || status == errSecItemNotFound
    }
    let v = [kSecValueData as String: Data((e == .custom ? endpoint + "\n" + value : value).utf8)]
    let status = SecItemUpdate(q as CFDictionary, v as CFDictionary)
    if status == errSecItemNotFound {
      return SecItemAdd(q.merging(v) { _, new in new } as CFDictionary, nil) == errSecSuccess
    }
    return status == errSecSuccess
  }
}
extension Engine {
  static var current: Engine {
    Engine(rawValue: UserDefaults.standard.string(forKey: "engine") ?? "") ?? .intelligence
  }
  var endpoint: String {
    self == .custom ? UserDefaults.standard.string(forKey: "customURL") ?? "" : ""
  }
  var model: String { UserDefaults.standard.string(forKey: "model." + rawValue) ?? defaultModel }
}
