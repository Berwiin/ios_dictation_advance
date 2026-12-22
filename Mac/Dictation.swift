import AppKit
import ApplicationServices
import AVFoundation

/// Nahrávání, přepis a vložení textu na Macu.
@MainActor
final class Dictation: ObservableObject {
    enum Phase { case idle, recording, transcribing }

    @Published private(set) var phase = Phase.idle
    @Published private(set) var status = ""
    @Published private(set) var lastText = ""
    @Published private(set) var canPaste = AXIsProcessTrusted()

    private static let maxSeconds = 600.0
    private let file = FileManager.default.temporaryDirectory.appendingPathComponent("diktuj.wav")
    private var recorder: AVAudioRecorder?
    private var limitTimer: Timer?
    private var pressedAt: Date?
    private var insertWhenDone = false

    init() {
        HotKey.shared.onPress = { [weak self] in self?.hotKeyPressed() }
        HotKey.shared.onRelease = { [weak self] in self?.hotKeyReleased() }
        applyHotKey()
    }

    static var savedCombo: HotKey.Combo {
        HotKey.Combo(rawValue: SharedStore.defaults.string(forKey: "hotKey") ?? "") ?? .controlOptionD
    }

    func applyHotKey() {
        let combo = Self.savedCombo
        status = HotKey.shared.register(combo) ? "" :
            String(format: L("Zkratku %@ už používá jiná aplikace.", "Another app already uses %@."), combo.title)
    }

    // MARK: - Ovládání

    /// Krátké klepnutí zapne a vypne nahrávání, podržení nahrává do puštění.
    private func hotKeyPressed() {
        switch phase {
        case .idle:
            pressedAt = Date()
            start(insert: true)
        case .recording:
            pressedAt = nil
            stop()
        case .transcribing:
            break
        }
    }

    private func hotKeyReleased() {
        guard phase == .recording, let pressedAt, Date().timeIntervalSince(pressedAt) > 0.6 else { return }
        self.pressedAt = nil
        stop()
    }

    func buttonTapped() {
        if phase == .recording { stop() } else if phase == .idle { start(insert: false) }
    }

    func requestPasteAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        canPaste = AXIsProcessTrustedWithOptions(options)
    }

    func refreshAccess() { canPaste = AXIsProcessTrusted() }

    // MARK: - Nahrávání

    private func start(insert: Bool) {
        guard SharedStore.hasAnyKey else {
            status = L("Nejdřív vlož API klíč.", "Add an API key first.")
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            break
        case .notDetermined:
            status = L("Povol mikrofon a zkus to znovu.", "Allow the microphone and try again.")
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
            return
        default:
            status = L("Povol mikrofon v Nastavení systému, Soukromí.", "Allow the microphone in System Settings, Privacy.")
            return
        }
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16_000.0, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
        ]
        guard let recorder = try? AVAudioRecorder(url: file, settings: settings), recorder.record() else {
            status = L("Mikrofon se nepodařilo zapnout.", "The microphone could not start.")
            return
        }
        self.recorder = recorder
        insertWhenDone = insert
        phase = .recording
        status = L("Poslouchám", "Listening")
        NSSound(named: "Pop")?.play()
        limitTimer = Timer.scheduledTimer(withTimeInterval: Self.maxSeconds, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.stop() }
        }
    }

    private func stop() {
        guard phase == .recording, let recorder else { return }
        limitTimer?.invalidate()
        recorder.stop()
        self.recorder = nil
        NSSound(named: "Tink")?.play()
        let pcm = Self.readSamples(file)
        try? FileManager.default.removeItem(at: file)
        guard let pcm, pcm.count > 12_800 else {
            phase = .idle
            status = L("Nahrávka je moc krátká.", "The recording is too short.")
            return
        }
        phase = .transcribing
        status = L("Přepisuju", "Transcribing")
        Task {
            do {
                let result = try await Transcriber.transcribe(
                    pcm, language: SharedStore.language, preferred: SharedStore.provider)
                deliver(result)
            } catch {
                status = error.localizedDescription
            }
            phase = .idle
        }
    }

    private static func readSamples(_ url: URL) -> Data? {
        guard let audio = try? AVAudioFile(forReading: url, commonFormat: .pcmFormatInt16, interleaved: true),
              audio.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: AVAudioFrameCount(audio.length)),
              (try? audio.read(into: buffer)) != nil,
              let samples = buffer.int16ChannelData
        else { return nil }
        return Data(bytes: samples[0], count: Int(buffer.frameLength) * 2)
    }

    // MARK: - Vložení

    private func deliver(_ result: Transcription) {
        guard !result.text.isEmpty else {
            status = L("Nerozuměl jsem žádným slovům.", "I could not make out any words.")
            return
        }
        lastText = result.text
        refreshAccess()
        let source = result.provider == SharedStore.provider ? "" : " (\(result.provider.name))"
        if insertWhenDone, canPaste {
            paste(result.text)
            status = L("Vloženo", "Inserted") + source
        } else {
            copyLast()
            status = L("Zkopírováno, vlož přes ⌘V", "Copied, paste with ⌘V") + source
        }
    }

    func copyLast() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lastText, forType: .string)
    }

    /// Vloží text přes schránku a její původní obsah pak vrátí.
    private func paste(_ text: String) {
        let board = NSPasteboard.general
        let saved = (board.pasteboardItems ?? []).map { item -> NSPasteboardItem in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
        board.clearContents()
        board.setString(text, forType: .string)
        let change = board.changeCount

        let source = CGEventSource(stateID: .privateState)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard !saved.isEmpty, board.changeCount == change else { return }
            board.clearContents()
            board.writeObjects(saved)
        }
    }
}
