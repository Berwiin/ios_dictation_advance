import Foundation
import Security

/// Nastavení a API klíč společné pro aplikaci a klávesnici.
enum SharedStore {
    private static let baseGroup = "group.cz.berwiin.diktuj"
    private static let account = "api-key"

    #if os(iOS)
    /// SideStore při podpisu přidá k App Group ID týmu, proto se skutečný název hledá až za běhu.
    static let groupID: String? = candidateGroups().first {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
    }
    #else
    /// Na Macu je jen jedna aplikace, není s kým sdílet.
    static let groupID: String? = nil
    #endif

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

    private static func keychainItem(_ provider: Provider) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "cz.berwiin.diktuj.\(provider.rawValue)",
         kSecAttrAccount as String: account]
    }

    static func loadKey(_ provider: Provider) -> String? {
        var query = keychainItem(provider)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8), !key.isEmpty
        else { return nil }
        return key
    }

    static func saveKey(_ key: String, for provider: Provider) -> SaveResult {
        deleteKey(provider)
        var attributes = keychainItem(provider)
        attributes[kSecValueData as String] = Data(key.utf8)
        #if os(iOS)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        #endif
        if let groupID {
            var shared = attributes
            shared[kSecAttrAccessGroup as String] = groupID
            if SecItemAdd(shared as CFDictionary, nil) == errSecSuccess { return .shared }
        }
        return SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess ? .localOnly : .failed
    }

    static func deleteKey(_ provider: Provider) {
        SecItemDelete(keychainItem(provider) as CFDictionary)
    }

    static var hasAnyKey: Bool { Provider.allCases.contains { loadKey($0) != nil } }

    /// Předpona, podle které klávesnice pozná klíče předané přes schránku.
    static let pasteboardPrefix = "diktuj-keys:"

    // MARK: - Nastavení

    enum Keys {
        static let interface = "interface"
        /// Právě zapnutý jazyk, mění ho i tlačítko na klávesnici.
        static let language = "language"
        static let firstLanguage = "firstLanguage"
        static let secondLanguage = "secondLanguage"
        static let provider = "provider"
        static let autoStart = "autoStart"
        static let returnAfter = "returnAfter"
    }


    static var interfaceLanguage: String {
        if let chosen = defaults.string(forKey: Keys.interface), Languages.main.contains(chosen) { return chosen }
        return Languages.system.first { Languages.main.contains($0) } ?? "en"
    }

    static let defaultFirstLanguage = Languages.system.first ?? "en"
    static let defaultSecondLanguage = Languages.system.dropFirst().first
        ?? (defaultFirstLanguage == "en" ? Languages.auto : "en")

    static var language: String {
        get { defaults.string(forKey: Keys.language) ?? defaults.string(forKey: Keys.firstLanguage) ?? defaultFirstLanguage }
        set { defaults.set(newValue, forKey: Keys.language) }
    }

    /// Jazyky, mezi kterými přepíná tlačítko na klávesnici.
    static var quickLanguages: [String] {
        let first = defaults.string(forKey: Keys.firstLanguage) ?? defaultFirstLanguage
        let second = defaults.string(forKey: Keys.secondLanguage) ?? defaultSecondLanguage
        var result: [String] = []
        for code in [first, second, Languages.auto] where !result.contains(code) { result.append(code) }
        return result
    }

    static var provider: Provider { Provider(rawValue: defaults.string(forKey: Keys.provider) ?? "") ?? .groq }
    static var autoStart: Bool { defaults.bool(forKey: Keys.autoStart) }
    static var returnAfter: Bool { defaults.bool(forKey: Keys.returnAfter) }
}
