import AVFoundation
import UIKit

@objc(KeyboardViewController)
final class KeyboardViewController: UIInputViewController {
    private enum Phase { case idle, starting, recording, transcribing }

    private static let maxSeconds = 180.0
    private static let bytesPerSecond = WebAudioCapture.sampleRate * 2

    private let capture = WebAudioCapture()
    private var phase = Phase.idle { didSet { render() } }
    private var audio = Data()
    private var peak: Float = 0
    /// Nahrávka, kterou se nepovedlo přepsat, aby šla poslat znovu.
    private var pendingAudio: Data?
    private var lastInserted: String?
    private var discardOnEnd = false
    private var wantsAutoStart = false
    private var isOnScreen = false
    private var deleteTimer: Timer?

    private let statusLabel = UILabel()
    private let pulse = UIView()
    private let micButton = UIButton(type: .custom)
    private let languageButton = KeyButton(title: "")
    private let sideButton = KeyButton(symbol: "arrow.uturn.backward")
    private let deleteButton = KeyButton(symbol: "delete.left")
    private let globeButton = KeyButton(symbol: "globe")
    private let spaceButton = KeyButton(title: " ")
    private let returnButton = KeyButton(symbol: "return")

    // MARK: - Životní cyklus

    override func viewDidLoad() {
        super.viewDidLoad()
        buildView()
        capture.onReady = { [weak self] in
            self?.render()
            self?.autoStartIfNeeded()
        }
        capture.onStarted = { [weak self] in
            guard let self, self.phase == .starting else { return }
            self.phase = .recording
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        capture.onAudio = { [weak self] data, rms in self?.received(data, rms: rms) }
        capture.onEnded = { [weak self] reason in self?.captureEnded(reason) }
        capture.attach(to: view)
        render()
        showHint()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        wantsAutoStart = SharedStore.autoStart
        render()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isOnScreen = true
        autoStartIfNeeded()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isOnScreen = false
        wantsAutoStart = false
        stopDeleting()
        if capture.isCapturing {
            // Po schování klávesnice není kam psát. Nahrávka zůstane k odeslání.
            discardOnEnd = true
            capture.stop()
            if isUsable(audio) { pendingAudio = audio }
            setStatus(L("Nahrávání se přerušilo.", "Recording was interrupted."))
            render()
        }
    }

    private func autoStartIfNeeded() {
        guard wantsAutoStart, isOnScreen, capture.isReady, phase == .idle,
              pendingAudio == nil, SharedStore.hasAnyKey else { return }
        wantsAutoStart = false
        startRecording()
    }

    // MARK: - Nahrávání

    @objc private func micTapped() {
        switch phase {
        case .idle: startRecording()
        case .starting, .recording: capture.stop()
        case .transcribing: break
        }
    }

    private func startRecording() {
        guard capture.isReady else { return }
        guard hasFullAccess else {
            return setStatus(L("Zapni této klávesnici Povolit plný přístup v Nastavení.",
                               "Turn on Allow Full Access for this keyboard in Settings."))
        }
        guard AVAudioApplication.shared.recordPermission == .granted else {
            return setStatus(L("Otevři aplikaci Diktuj a povol mikrofon.",
                               "Open the Diktuj app and allow the microphone."))
        }
        guard SharedStore.hasAnyKey || importKeysFromPasteboard() else {
            return setStatus(missingKeyText)
        }
        audio = Data()
        peak = 0
        pendingAudio = nil
        discardOnEnd = false
        setStatus(L("Zapínám mikrofon", "Starting microphone"))
        phase = .starting
        capture.start()
    }

    private var missingKeyText: String {
        L("Chybí API klíč. Ulož ho v aplikaci Diktuj.", "The API key is missing. Save it in the Diktuj app.")
    }

    /// Záložní cesta, když podpis aplikace nedovolí sdílet Klíčenku.
    private func importKeysFromPasteboard() -> Bool {
        guard UIPasteboard.general.hasStrings,
              let text = UIPasteboard.general.string, text.hasPrefix(SharedStore.pasteboardPrefix),
              let keys = try? JSONDecoder().decode(
                [String: String].self, from: Data(text.dropFirst(SharedStore.pasteboardPrefix.count).utf8))
        else { return false }
        for (name, key) in keys {
            if let provider = Provider(rawValue: name) { _ = SharedStore.saveKey(key, for: provider) }
        }
        UIPasteboard.general.items = []
        return SharedStore.hasAnyKey
    }

    private func received(_ data: Data, rms: Float) {
        guard phase == .recording || phase == .starting else { return }
        audio.append(data)
        peak = max(peak, rms)
        let seconds = Double(audio.count) / Self.bytesPerSecond
        let clock = String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
        setStatus(L("Poslouchám", "Listening") + " " + clock)
        let scale = 1 + CGFloat(min(rms * 6, 0.6))
        UIView.animate(withDuration: 0.1, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
            self.pulse.transform = CGAffineTransform(scaleX: scale, y: scale)
        }
        if seconds >= Self.maxSeconds { capture.stop() }
    }

    private func captureEnded(_ reason: String) {
        pulse.transform = .identity
        if discardOnEnd {
            discardOnEnd = false
            phase = .idle
            return
        }
        if reason.hasPrefix("failed") || reason.hasPrefix("start failed") {
            phase = .idle
            return setStatus(L("Mikrofon se nepodařilo zapnout.", "The microphone could not start.") + " " + reason)
        }
        guard isUsable(audio) else {
            phase = .idle
            return setStatus(L("Nahrávka je moc krátká.", "The recording is too short."))
        }
        guard peak > 0.002 else {
            phase = .idle
            return setStatus(L("Nic jsem neslyšel.", "I did not hear anything."))
        }
        transcribe(audio)
    }

    private func isUsable(_ data: Data) -> Bool {
        Double(data.count) > Self.bytesPerSecond * 0.4
    }

    // MARK: - Přepis

    private func transcribe(_ data: Data) {
        pendingAudio = data
        audio = Data()
        setStatus(L("Přepisuju", "Transcribing"))
        phase = .transcribing
        Task { @MainActor [weak self] in
            do {
                let result = try await Transcriber.transcribe(
                    data, language: SharedStore.language, preferred: SharedStore.provider)
                self?.finish(with: result)
            } catch {
                self?.setStatus(error.localizedDescription)
                self?.phase = .idle
            }
        }
    }

    private func finish(with result: Transcription) {
        let text = result.text
        guard isOnScreen else {
            // Nahrávka zůstává v pendingAudio, takže jde přepsat znovu.
            setStatus(L("Klávesnice se schovala dřív, než přišel text.", "The keyboard closed before the text arrived."))
            phase = .idle
            return
        }
        pendingAudio = nil
        if text.isEmpty {
            setStatus(L("Nerozuměl jsem žádným slovům.", "I could not make out any words."))
        } else {
            insertDictation(text)
            if result.provider == SharedStore.provider {
                showHint()
            } else {
                setStatus(L("Přepsáno přes", "Transcribed by") + " " + result.provider.name)
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        phase = .idle
        if !text.isEmpty, SharedStore.returnAfter { advanceToNextInputMode() }
    }

    private func insertDictation(_ text: String) {
        var output = text
        if let last = textDocumentProxy.documentContextBeforeInput?.last,
           !last.isWhitespace, !"([{„\"".contains(last) {
            output = " " + output
        }
        textDocumentProxy.insertText(output)
        lastInserted = output
    }

    // MARK: - Ostatní klávesy

    /// Levé tlačítko: zrušit nahrávání, poslat znovu, nebo vzít zpět poslední diktát.
    @objc private func sideTapped() {
        if phase == .recording || phase == .starting {
            discardOnEnd = true
            audio = Data()
            capture.stop()
            setStatus(L("Zrušeno.", "Cancelled."))
        } else if let pendingAudio, phase == .idle {
            transcribe(pendingAudio)
        } else if let text = lastInserted {
            let before = textDocumentProxy.documentContextBeforeInput ?? ""
            // Systém občas vrátí jen konec textu, proto se porovnává oběma směry.
            if !before.isEmpty, before.hasSuffix(text) || text.hasSuffix(before) {
                for _ in 0..<text.count { textDocumentProxy.deleteBackward() }
            } else {
                setStatus(L("Text se mezitím změnil, smaž ho ručně.", "The text has changed, delete it manually."))
            }
            lastInserted = nil
            render()
        }
    }

    @objc private func languageTapped() {
        let options = SharedStore.quickLanguages
        let index = options.firstIndex(of: SharedStore.language) ?? options.count - 1
        SharedStore.language = options[(index + 1) % options.count]
        if phase == .idle { setStatus(Languages.name(SharedStore.language)) }
        render()
    }

    private func insertKey(_ text: String) {
        textDocumentProxy.insertText(text)
        lastInserted = nil
        render()
    }

    @objc private func spaceTapped() { insertKey(" ") }
    @objc private func returnTapped() { insertKey("\n") }
    @objc private func punctuationTapped(_ sender: UIButton) { insertKey(sender.title(for: .normal) ?? "") }

    @objc private func deleteDown() {
        textDocumentProxy.deleteBackward()
        lastInserted = nil
        render()
        deleteTimer?.invalidate()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.repeatDeleting() }
        }
    }

    private func repeatDeleting() {
        guard deleteTimer != nil else { return }
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.deleteTimer != nil else { return }
                self.textDocumentProxy.deleteBackward()
            }
        }
    }

    @objc private func stopDeleting() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    // MARK: - Vzhled

    private func buildView() {
        let height = view.heightAnchor.constraint(equalToConstant: 232)
        height.priority = UILayoutPriority(999)
        height.isActive = true

        statusLabel.font = .systemFont(ofSize: 14, weight: .medium)
        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 2
        statusLabel.adjustsFontSizeToFitWidth = true
        statusLabel.minimumScaleFactor = 0.8

        pulse.layer.cornerRadius = 42
        pulse.isUserInteractionEnabled = false
        micButton.layer.cornerRadius = 42
        micButton.tintColor = .white
        micButton.addTarget(self, action: #selector(micTapped), for: .touchUpInside)

        languageButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        languageButton.addTarget(self, action: #selector(languageTapped), for: .touchUpInside)
        sideButton.addTarget(self, action: #selector(sideTapped), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(deleteDown), for: .touchDown)
        deleteButton.addTarget(self, action: #selector(stopDeleting),
                               for: [.touchUpInside, .touchUpOutside, .touchCancel])
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        spaceButton.addTarget(self, action: #selector(spaceTapped), for: .touchUpInside)
        returnButton.addTarget(self, action: #selector(returnTapped), for: .touchUpInside)

        let punctuation = [",", ".", "?", "!"].map { character -> KeyButton in
            let button = KeyButton(title: character)
            button.titleLabel?.font = .systemFont(ofSize: 21)
            button.addTarget(self, action: #selector(punctuationTapped(_:)), for: .touchUpInside)
            return button
        }
        let row = UIStackView(arrangedSubviews: [globeButton, punctuation[0], punctuation[1], spaceButton,
                                                 punctuation[2], punctuation[3], returnButton])
        row.spacing = 6

        for subview in [statusLabel, languageButton, pulse, micButton, sideButton, deleteButton, row] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            languageButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            languageButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            languageButton.widthAnchor.constraint(equalToConstant: 60),
            languageButton.heightAnchor.constraint(equalToConstant: 32),
            statusLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 72),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -72),
            statusLabel.heightAnchor.constraint(equalToConstant: 36),

            micButton.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 12),
            micButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            micButton.widthAnchor.constraint(equalToConstant: 84),
            micButton.heightAnchor.constraint(equalToConstant: 84),
            pulse.centerXAnchor.constraint(equalTo: micButton.centerXAnchor),
            pulse.centerYAnchor.constraint(equalTo: micButton.centerYAnchor),
            pulse.widthAnchor.constraint(equalTo: micButton.widthAnchor),
            pulse.heightAnchor.constraint(equalTo: micButton.heightAnchor),
        ])
        NSLayoutConstraint.activate([
            sideButton.centerYAnchor.constraint(equalTo: micButton.centerYAnchor),
            sideButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            sideButton.widthAnchor.constraint(equalToConstant: 60),
            sideButton.heightAnchor.constraint(equalToConstant: 46),
            deleteButton.centerYAnchor.constraint(equalTo: micButton.centerYAnchor),
            deleteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            deleteButton.widthAnchor.constraint(equalToConstant: 60),
            deleteButton.heightAnchor.constraint(equalToConstant: 46),

            row.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            row.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            row.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            row.heightAnchor.constraint(equalToConstant: 46),
            globeButton.widthAnchor.constraint(equalToConstant: 44),
            returnButton.widthAnchor.constraint(equalToConstant: 60),
        ])
        NSLayoutConstraint.activate(punctuation.map { $0.widthAnchor.constraint(equalToConstant: 36) })
    }

    private func render() {
        guard isViewLoaded else { return }
        globeButton.isHidden = !needsInputModeSwitchKey
        globeButton.accessibilityLabel = L("Další klávesnice", "Next keyboard")
        deleteButton.accessibilityLabel = L("Smazat", "Delete")
        returnButton.accessibilityLabel = L("Nový řádek", "Return")
        spaceButton.setTitle(L("mezera", "space"), for: .normal)

        languageButton.setTitle(Languages.shortLabel(SharedStore.language), for: .normal)
        languageButton.accessibilityLabel = L("Jazyk diktování", "Dictation language")
        languageButton.accessibilityValue = Languages.name(SharedStore.language)

        let active = phase == .recording || phase == .starting
        let busy = phase == .transcribing || !capture.isReady
        let color: UIColor = active ? .systemRed : (busy ? .systemGray : .systemOrange)
        micButton.backgroundColor = color
        pulse.backgroundColor = color.withAlphaComponent(0.3)
        let symbol = active ? "stop.fill" : (phase == .transcribing ? "ellipsis" : "mic.fill")
        let configuration = UIImage.SymbolConfiguration(pointSize: 32, weight: .semibold)
        micButton.setImage(UIImage(systemName: symbol, withConfiguration: configuration), for: .normal)
        micButton.accessibilityLabel = active ? L("Ukončit diktování", "Stop dictation") : L("Diktovat", "Dictate")
        micButton.isEnabled = !busy

        if active {
            setSide("xmark", L("Zrušit nahrávání", "Cancel recording"), enabled: true)
        } else if pendingAudio != nil {
            setSide("arrow.clockwise", L("Přepsat znovu", "Transcribe again"), enabled: phase == .idle)
        } else {
            setSide("arrow.uturn.backward", L("Vzít zpět diktát", "Undo dictation"), enabled: lastInserted != nil)
        }
    }

    private func setSide(_ symbol: String, _ label: String, enabled: Bool) {
        sideButton.setSymbol(symbol)
        sideButton.accessibilityLabel = label
        sideButton.isEnabled = enabled
        sideButton.alpha = enabled ? 1 : 0.35
    }

    private func showHint() { setStatus(L("Klepni na mikrofon a mluv", "Tap the microphone and speak")) }
    private func setStatus(_ text: String) { statusLabel.text = text }
}
