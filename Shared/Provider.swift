import Foundation

/// Služby na přepis, které mají bezplatný tarif nebo kredit a umí česky s interpunkcí.
enum Provider: String, CaseIterable, Identifiable {
    case groq, gemini, elevenlabs, deepgram

    var id: String { rawValue }

    static var withKey: Set<Provider> { Set(allCases.filter { SharedStore.loadKey($0) != nil }) }

    var name: String {
        switch self {
        case .groq: return "Groq Whisper"
        case .gemini: return "Google Gemini"
        case .elevenlabs: return "ElevenLabs Scribe"
        case .deepgram: return "Deepgram Nova"
        }
    }

    var keyURL: URL {
        switch self {
        case .groq: return URL(string: "https://console.groq.com/keys")!
        case .gemini: return URL(string: "https://aistudio.google.com/apikey")!
        case .elevenlabs: return URL(string: "https://elevenlabs.io/app/settings/api-keys")!
        case .deepgram: return URL(string: "https://console.deepgram.com")!
        }
    }

    /// Stav z prosince 2026, limity si služby mění.
    var freeAllowance: String {
        switch self {
        case .groq: return L("Zdarma až 8 hodin zvuku denně", "Free, up to 8 hours of audio a day")
        case .gemini: return L("Zdarma, Google může nahrávky použít ke zlepšování služeb",
                               "Free, Google may use recordings to improve its products")
        case .elevenlabs: return L("Zdarma asi 4,5 hodiny měsíčně, jen nekomerčně",
                                   "Free, about 4.5 hours a month, non commercial")
        case .deepgram: return L("Jednorázový kredit 200 dolarů", "One time 200 dollar credit")
        }
    }
}
