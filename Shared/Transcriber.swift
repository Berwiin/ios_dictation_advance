import Foundation

struct Transcription {
    let text: String
    let provider: Provider
}

struct TranscriptionError: LocalizedError {
    let message: String
    /// Bez internetu nemá smysl zkoušet další službu.
    var isOffline = false
    var errorDescription: String? { message }
}

/// Přepis nahrávky (16 kHz, mono, Int16 PCM).
enum Transcriber {
    /// Zkusí zvolenou službu a při chybě postupně další, ke kterým je uložený klíč.
    static func transcribe(_ pcm: Data, language: String, preferred: Provider) async throws -> Transcription {
        let order = [preferred] + Provider.allCases.filter { $0 != preferred }
        var firstError: Error?
        for provider in order {
            guard let key = SharedStore.loadKey(provider) else { continue }
            do {
                let text = try await request(provider, key: key, pcm: pcm, language: language)
                return Transcription(text: text.trimmingCharacters(in: .whitespacesAndNewlines), provider: provider)
            } catch {
                if let error = error as? TranscriptionError, error.isOffline { throw error }
                if firstError == nil { firstError = error }
            }
        }
        throw firstError ?? TranscriptionError(message: L("Chybí API klíč.", "The API key is missing."))
    }

    private static func request(_ provider: Provider, key: String, pcm: Data, language: String) async throws -> String {
        switch provider {
        case .groq: return try await groq(key, pcm, language)
        case .gemini: return try await gemini(key, pcm, language)
        case .elevenlabs: return try await elevenLabs(key, pcm, language)
        case .deepgram: return try await deepgram(key, pcm, language)
        }
    }

    // MARK: - Služby

    private static func groq(_ key: String, _ pcm: Data, _ language: String) async throws -> String {
        var fields = [("model", "whisper-large-v3"), ("response_format", "json"), ("temperature", "0")]
        if language != "auto" { fields.append(("language", language)) }
        // Ukázka stylu vede model k čárkám, otazníkům a velkým písmenům.
        switch language {
        case "cs": fields.append(("prompt", "Ahoj, jak se máš? Myslím, že dorazím v pět, ale ještě se ozvu."))
        case "en": fields.append(("prompt", "Hi, how are you? I think I'll be there at five, but I'll let you know."))
        default: break
        }
        var request = URLRequest(url: URL(string: "https://api.groq.com/openai/v1/audio/transcriptions")!)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let json = try await send(&request, multipart: fields, pcm: pcm, provider: .groq)
        return try text(json["text"], .groq)
    }

    private static func elevenLabs(_ key: String, _ pcm: Data, _ language: String) async throws -> String {
        var fields = [("model_id", "scribe_v3"), ("tag_audio_events", "false"),
                      ("timestamps_granularity", "none"), ("no_verbatim", "true")]
        if language != "auto" { fields.append(("language_code", language)) }
        var request = URLRequest(url: URL(string: "https://api.elevenlabs.io/v1/speech-to-text")!)
        request.setValue(key, forHTTPHeaderField: "xi-api-key")
        let json = try await send(&request, multipart: fields, pcm: pcm, provider: .elevenlabs)
        return try text(json["text"], .elevenlabs)
    }

    private static func deepgram(_ key: String, _ pcm: Data, _ language: String) async throws -> String {
        var components = URLComponents(string: "https://api.deepgram.com/v1/listen")!
        components.queryItems = [
            URLQueryItem(name: "model", value: "nova-3"),
            URLQueryItem(name: "smart_format", value: "true"),
            URLQueryItem(name: "punctuate", value: "true"),
            language == "auto" ? URLQueryItem(name: "detect_language", value: "true")
                               : URLQueryItem(name: "language", value: language),
        ]
        var request = URLRequest(url: components.url!)
        request.setValue("Token \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("audio/wav", forHTTPHeaderField: "Content-Type")
        let json = try await send(&request, body: wav(pcm), provider: .deepgram)
        let results = json["results"] as? [String: Any]
        let channel = (results?["channels"] as? [[String: Any]])?.first
        let alternative = (channel?["alternatives"] as? [[String: Any]])?.first
        return try text(alternative?["transcript"], .deepgram)
    }

    private static func gemini(_ key: String, _ pcm: Data, _ language: String) async throws -> String {
        let codes = ["cs": "cs-CZ", "sk": "sk-SK", "en": "en-US"]
        let languages = codes[language].map { "\"\($0)\"" } ?? ""
        // Režim SMART doplní interpunkci a vynechá zakoktání.
        var body = Data(#"{"contents":[{"parts":[{"inlineData":{"mimeType":"audio/wav","data":""#.utf8)
        body.append(wav(pcm).base64EncodedData())
        body.append(Data(#""}}]}],"generationConfig":{"audioTranscriptionConfig":{"mode":"SMART","languageCodes":[\#(languages)]}}}"#.utf8))
        var request = URLRequest(url: URL(string:
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-transcribe:generateContent")!)
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let json = try await send(&request, body: body, provider: .gemini)
        let candidate = (json["candidates"] as? [[String: Any]])?.first
        let parts = (candidate?["content"] as? [String: Any])?["parts"] as? [[String: Any]]
        let pieces = parts?.compactMap { part in
            part["text"] as? String ?? (part["audioTranscription"] as? [String: Any])?["text"] as? String
        } ?? []
        return try text(pieces.isEmpty ? nil : pieces.joined(), .gemini)
    }

    // MARK: - Síť

    private static func text(_ value: Any?, _ provider: Provider) throws -> String {
        guard let text = value as? String else {
            throw TranscriptionError(message: provider.name + ": " + L("nečekaná odpověď.", "unexpected response."))
        }
        return text
    }

    private static func send(_ request: inout URLRequest, multipart fields: [(String, String)],
                             pcm: Data, provider: Provider) async throws -> [String: Any] {
        let boundary = "diktuj-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var body = Data()
        for (name, value) in fields {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"audio.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8))
        body.append(wav(pcm))
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return try await send(&request, body: body, provider: provider)
    }

    private static func send(_ request: inout URLRequest, body: Data, provider: Provider) async throws -> [String: Any] {
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.upload(for: request, from: body)
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .dataNotAllowed:
                throw TranscriptionError(message: L("Není připojení k internetu.", "No internet connection."), isOffline: true)
            case .timedOut:
                throw TranscriptionError(message: provider.name + ": " + L("trvalo to moc dlouho.", "timed out."))
            default:
                throw TranscriptionError(message: provider.name + ": " + error.localizedDescription)
            }
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        guard status == 200 else {
            throw TranscriptionError(message: provider.name + ": " + describe(status, json))
        }
        return json
    }

    private static func describe(_ status: Int, _ json: [String: Any]) -> String {
        switch status {
        case 401, 403: return L("klíč neplatí nebo nemá oprávnění.", "the key is not valid or lacks permission.")
        case 402, 429: return L("vyčerpaný bezplatný limit.", "free limit reached.")
        default:
            let detail = (json["error"] as? [String: Any])?["message"] as? String
                ?? (json["detail"] as? [String: Any])?["message"] as? String
                ?? json["err_msg"] as? String
            return L("chyba", "error") + " \(status). " + (detail ?? "")
        }
    }

    private static func wav(_ pcm: Data) -> Data {
        var file = Data(capacity: pcm.count + 44)
        func add(_ text: String) { file.append(Data(text.utf8)) }
        func add32(_ value: Int) { withUnsafeBytes(of: UInt32(value).littleEndian) { file.append(contentsOf: $0) } }
        func add16(_ value: Int) { withUnsafeBytes(of: UInt16(value).littleEndian) { file.append(contentsOf: $0) } }
        add("RIFF"); add32(36 + pcm.count); add("WAVE")
        add("fmt "); add32(16); add16(1); add16(1); add32(16_000); add32(32_000); add16(2); add16(16)
        add("data"); add32(pcm.count)
        file.append(pcm)
        return file
    }
}
