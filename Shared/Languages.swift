import Foundation

/// Jazyky aplikace a diktování.
enum Languages {
    static let auto = "auto"

    /// Do těchto jazyků je přeložená aplikace a v nabídce diktování jsou nahoře.
    static let main = ["cs", "sk", "en", "de", "pl", "uk", "fr", "es", "it", "pt", "zh", "ja"]

    /// Další jazyky diktování. Které z nich fungují, záleží na zvolené službě.
    static let others = [
        "af", "am", "ar", "as", "az", "ba", "be", "bg", "bn", "bo", "br", "bs", "ca", "cy", "da", "el", "et", "eu",
        "fa", "fi", "fo", "gl", "gu", "ha", "haw", "he", "hi", "hr", "ht", "hu", "hy", "id", "is", "jv", "ka", "kk",
        "km", "kn", "ko", "la", "lb", "ln", "lo", "lt", "lv", "mg", "mi", "mk", "ml", "mn", "mr", "ms", "mt", "my",
        "ne", "nl", "nn", "no", "oc", "pa", "ps", "ro", "ru", "sa", "sd", "si", "sl", "sn", "so", "sq", "sr", "su",
        "sv", "sw", "ta", "te", "tg", "th", "tk", "tl", "tr", "tt", "ur", "uz", "vi", "yi", "yo", "yue",
    ]

    /// Jazyky nastavené v systému, které umíme diktovat.
    static let system: [String] = {
        let aliases = ["nb": "no", "fil": "tl", "iw": "he"]
        var result: [String] = []
        for identifier in Locale.preferredLanguages {
            let code = Locale(identifier: identifier).language.languageCode?.identifier ?? ""
            let known = aliases[code] ?? code
            if (main + others).contains(known), !result.contains(known) { result.append(known) }
        }
        return result
    }()

    /// Název v jazyce aplikace.
    static func name(_ code: String) -> String {
        if code == auto { return L("Poznat sám", "Detect") }
        return capitalized(Locale(identifier: SharedStore.interfaceLanguage).localizedString(forLanguageCode: code) ?? code)
    }

    /// Název v jazyce samotném, třeba Deutsch.
    static func ownName(_ code: String) -> String {
        capitalized(Locale(identifier: code).localizedString(forLanguageCode: code) ?? code)
    }

    private static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    static func shortLabel(_ code: String) -> String { code == "cs" ? "CZ" : code.uppercased() }

    /// Kódy, které zná Gemini. Bez kódu si jazyk pozná samo.
    static let gemini = [
        "af": "af-ZA", "am": "am-ET", "ar": "ar-EG", "as": "as-IN", "az": "az-AZ", "be": "be-BY", "bg": "bg-BG",
        "bn": "bn-BD", "bs": "bs-BA", "ca": "ca-ES", "cs": "cs-CZ", "da": "da-DK", "de": "de-DE", "el": "el-GR",
        "en": "en-US", "es": "es-419", "et": "et-EE", "fa": "fa-IR", "fi": "fi-FI", "fr": "fr-FR", "gl": "gl-ES",
        "gu": "gu-IN", "ha": "ha-NG", "he": "he-IL", "hi": "hi-IN", "hr": "hr-HR", "hu": "hu-HU", "hy": "hy-AM",
        "id": "id-ID", "is": "is-IS", "it": "it-IT", "ja": "ja-JP", "jv": "jv-ID", "ka": "ka-GE", "kk": "kk-KZ",
        "km": "km-KH", "kn": "kn-IN", "ko": "ko-KR", "ln": "ln-CD", "lt": "lt-LT", "lv": "lv-LV", "mk": "mk-MK",
        "ml": "ml-IN", "mn": "mn-MN", "mr": "mr-IN", "ms": "ms-MY", "mt": "mt-MT", "my": "my-MM", "ne": "ne-NP",
        "nl": "nl-NL", "no": "nb-NO", "pa": "pa-IN", "pl": "pl-PL", "pt": "pt-PT", "ro": "ro-RO", "ru": "ru-RU",
        "sd": "sd-Arab-IN", "sk": "sk-SK", "sl": "sl-SI", "sr": "sr-RS", "sv": "sv-SE", "sw": "sw-KE", "te": "te-IN",
        "tg": "tg-TJ", "th": "th-TH", "tl": "fil-PH", "tr": "tr-TR", "uk": "uk-UA", "uz": "uz-UZ", "vi": "vi-VN",
        "yue": "yue-Hant-HK", "zh": "cmn-Hans-CN",
    ]

    /// Krátká ukázka stylu, která vede Whisper k čárkám, otazníkům a velkým písmenům.
    static let styleHints = [
        "cs": "Ahoj, jak se máš? Myslím, že dorazím v pět, ale ještě se ozvu.",
        "sk": "Ahoj, ako sa máš? Myslím, že prídem o piatej, ale ešte sa ozvem.",
        "en": "Hi, how are you? I think I'll be there at five, but I'll let you know.",
        "de": "Hallo, wie geht's dir? Ich denke, dass ich um fünf da bin, aber ich melde mich noch.",
        "pl": "Cześć, jak się masz? Myślę, że będę o piątej, ale jeszcze dam znać.",
        "uk": "Привіт, як справи? Думаю, що буду о п'ятій, але ще напишу.",
        "fr": "Salut, comment vas-tu ? Je pense arriver à cinq heures, mais je te redis.",
        "es": "Hola, ¿cómo estás? Creo que llegaré a las cinco, pero te aviso.",
        "it": "Ciao, come stai? Penso di arrivare alle cinque, ma ti faccio sapere.",
        "pt": "Olá, como estás? Acho que chego às cinco, mas ainda te aviso.",
        "zh": "你好，最近怎么样？我大概五点到，不过到时候再告诉你。",
        "ja": "こんにちは、元気ですか？五時ごろに着くと思いますが、また連絡します。",
    ]
}

/// Překlady rozhraní. Klíčem je anglický text, soubor Translations.json jde snadno doplnit.
enum Translations {
    private static let table: [String: [String: String]] = {
        guard let url = Bundle.main.url(forResource: "Translations", withExtension: "json"),
              let data = try? Data(contentsOf: url)
        else { return [:] }
        return (try? JSONDecoder().decode([String: [String: String]].self, from: data)) ?? [:]
    }()

    static func text(_ english: String, language: String) -> String { table[english]?[language] ?? english }
}

/// Text rozhraní ve zvoleném jazyce aplikace.
func L(_ czech: String, _ english: String) -> String {
    switch SharedStore.interfaceLanguage {
    case "cs": return czech
    case "en": return english
    case let language: return Translations.text(english, language: language)
    }
}
