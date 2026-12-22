import Foundation

struct TranscriptionError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Přepis nahrávky (16 kHz, mono, Int16 PCM) přes Whisper na Groq.
struct Transcriber {
    var apiKey: String
    var model: String
    /// "cs", "en", "sk", nebo "auto".
    var language: String

    private static let endpoint = URL(string: "https://api.groq.com/openai/v1/audio/transcriptions")!

    func transcribe(_ pcm: Data) async throws -> String {
        let boundary = "diktuj-\(UUID().uuidString)"
        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.upload(for: request, from: body(pcm, boundary: boundary))
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost:
                throw TranscriptionError(message: L("Není připojení k internetu.", "No internet connection."))
            case .timedOut:
                throw TranscriptionError(message: L("Přepis trval moc dlouho.", "Transcription timed out."))
            default:
                throw TranscriptionError(message: error.localizedDescription)
            }
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        guard status == 200, let text = json?["text"] as? String else {
            let detail = (json?["error"] as? [String: Any])?["message"] as? String
            throw TranscriptionError(message: Self.describe(status, detail: detail))
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func body(_ pcm: Data, boundary: String) -> Data {
        var fields = [("model", model), ("response_format", "json"), ("temperature", "0")]
        if language != "auto" { fields.append(("language", language)) }
        // Ukázka stylu vede model k čárkám, otazníkům a velkým písmenům.
        switch language {
        case "cs": fields.append(("prompt", "Ahoj, jak se máš? Myslím, že dorazím v pět, ale ještě se ozvu."))
        case "en": fields.append(("prompt", "Hi, how are you? I think I'll be there at five, but I'll let you know."))
        default: break
        }
        var body = Data()
        for (name, value) in fields {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"audio.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8))
        body.append(Self.wavHeader(byteCount: pcm.count))
        body.append(pcm)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return body
    }

    private static func wavHeader(byteCount: Int) -> Data {
        var header = Data()
        func add(_ text: String) { header.append(Data(text.utf8)) }
        func add32(_ value: Int) { withUnsafeBytes(of: UInt32(value).littleEndian) { header.append(contentsOf: $0) } }
        func add16(_ value: Int) { withUnsafeBytes(of: UInt16(value).littleEndian) { header.append(contentsOf: $0) } }
        add("RIFF"); add32(36 + byteCount); add("WAVE")
        add("fmt "); add32(16); add16(1); add16(1); add32(16_000); add32(32_000); add16(2); add16(16)
        add("data"); add32(byteCount)
        return header
    }

    private static func describe(_ status: Int, detail: String?) -> String {
        switch status {
        case 401, 403: return L("API klíč neplatí.", "The API key is not valid.")
        case 429: return L("Vyčerpaný bezplatný limit. Zkus to za chvíli.", "Free limit reached. Try again in a while.")
        default: return L("Chyba \(status).", "Error \(status).") + " " + (detail ?? L("Zkus to znovu.", "Please try again."))
        }
    }
}
