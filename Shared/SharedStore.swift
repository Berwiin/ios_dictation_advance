import Foundation
import Security

/// Text rozhraní v češtině nebo angličtině podle nastavení aplikace.
func L(_ czech: String, _ english: String) -> String {
    SharedStore.interfaceIsCzech ? czech : english
}

/// Nastavení a API klíč společné pro aplikaci a klávesnici.
enum SharedStore {
    private static let baseGroup = "group.cz.berwiin.diktuj"
    private static let service = "cz.berwiin.diktuj.groq"
    private static let account = "api-key"

    /// SideStore při podpisu přidá k App Group ID týmu, proto se skutečný název hledá až za běhu.
    static let groupID: String? = candidateGroups().first {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
    }

    static let defaults: UserDefaults = groupID.flatMap { UserDefaults(suiteName: $0) } ?? .standard

    private static func candidateGroups() -> [String] {
        var bundles = [Bundle.main.bundleURL]
        if Bundle.main.bundleURL.pathExtension == "appex" {
            bundles.append(Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent())
        }
        var found: [String] = []
        for url in bundles {
            if let info = NSDictionary(contentsOf: url.appendingPathComponent("Info.plist")),
               let groups = info["ALTAppGroups"] as? [String] {
                found += groups
            }
            found += provisionedGroups(url.appendingPathComponent("embedded.mobileprovision"))
        }
        return found.filter { $0.hasPrefix(baseGroup) } + [baseGroup]
    }

    private static func provisionedGroups(_ url: URL) -> [String] {
        guard let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(
                from: Data(data[start.lowerBound..<end.upperBound]), options: [], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any]
        else { return [] }
        return entitlements["com.apple.security.application-groups"] as? [String] ?? []
    }

    // MARK: - Klíč v Klíčence

    enum SaveResult { case shared, localOnly, failed }

    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    static func loadKey() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8), !key.isEmpty
        else { return nil }
        return key
    }

    static func saveKey(_ key: String) -> SaveResult {
        deleteKey()
        var attributes = baseQuery
        attributes[kSecValueData as String] = Data(key.utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        if let groupID {
            var shared = attributes
            shared[kSecAttrAccessGroup as String] = groupID
            if SecItemAdd(shared as CFDictionary, nil) == errSecSuccess { return .shared }
        }
        return SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess ? .localOnly : .failed
    }

    static func deleteKey() {
        SecItemDelete(baseQuery as CFDictionary)
    }

    /// Předpona, podle které klávesnice pozná klíč předaný přes schránku.
    static let pasteboardPrefix = "diktuj-key:"

    // MARK: - Nastavení

    enum Keys {
        static let interface = "interface"
        static let language = "language"
        static let model = "model"
        static let autoStart = "autoStart"
        static let returnAfter = "returnAfter"
    }

    static let defaultModel = "whisper-large-v3"
    static let defaultLanguage = "cs"

    static var interfaceIsCzech: Bool {
        switch defaults.string(forKey: Keys.interface) {
        case "cs": return true
        case "en": return false
        default:
            let system = Locale.preferredLanguages.first ?? "en"
            return system.hasPrefix("cs") || system.hasPrefix("sk")
        }
    }

    static var language: String {
        get { defaults.string(forKey: Keys.language) ?? defaultLanguage }
        set { defaults.set(newValue, forKey: Keys.language) }
    }
    static var model: String { defaults.string(forKey: Keys.model) ?? defaultModel }
    static var autoStart: Bool { defaults.bool(forKey: Keys.autoStart) }
    static var returnAfter: Bool { defaults.bool(forKey: Keys.returnAfter) }
}
