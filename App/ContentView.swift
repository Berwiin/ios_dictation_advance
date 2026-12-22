import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase

    @State private var keyInput = ""
    @State private var hasKey = SharedStore.loadKey() != nil
    @State private var needsHandover = SharedStore.groupID == nil
    @State private var keyMessage = ""
    @State private var microphone = AVAudioApplication.shared.recordPermission
    @State private var testText = ""

    @AppStorage(SharedStore.Keys.interface, store: SharedStore.defaults) private var interface = "system"
    @AppStorage(SharedStore.Keys.language, store: SharedStore.defaults) private var language = SharedStore.defaultLanguage
    @AppStorage(SharedStore.Keys.model, store: SharedStore.defaults) private var model = SharedStore.defaultModel
    @AppStorage(SharedStore.Keys.autoStart, store: SharedStore.defaults) private var autoStart = false
    @AppStorage(SharedStore.Keys.returnAfter, store: SharedStore.defaults) private var returnAfter = false

    var body: some View {
        NavigationStack {
            Form {
                keySection
                microphoneSection
                keyboardSection
                testSection
                settingsSection
            }
            .navigationTitle("Diktuj")
            .scrollDismissesKeyboard(.interactively)
            .id(interface)
        }
        .tint(.orange)
        .onChange(of: scenePhase) {
            microphone = AVAudioApplication.shared.recordPermission
        }
    }

    private var keySection: some View {
        Section {
            if hasKey {
                Label(L("Klíč je uložený", "Key saved"), systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                if needsHandover {
                    Button(L("Předat klíč klávesnici přes schránku", "Hand the key to the keyboard via clipboard"),
                           action: handOverKey)
                }
                Button(L("Smazat klíč", "Delete key"), role: .destructive) {
                    SharedStore.deleteKey()
                    hasKey = false
                    keyMessage = ""
                }
            } else {
                Link(L("Vytvořit klíč zdarma na groq.com", "Create a free key at groq.com"),
                     destination: URL(string: "https://console.groq.com/keys")!)
                SecureField(L("API klíč Groq", "Groq API key"), text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button(L("Uložit do Klíčenky", "Save to Keychain"), action: saveKey)
                    .disabled(trimmedKey.isEmpty)
            }
            if !keyMessage.isEmpty {
                Text(keyMessage).font(.footnote).foregroundStyle(.secondary)
            }
        } header: {
            Text(L("1. API klíč", "1. API key"))
        } footer: {
            Text(L("Nahrávky se posílají k přepisu do služby Groq.",
                   "Recordings are sent to Groq for transcription."))
        }
    }

    private var microphoneSection: some View {
        Section(L("2. Mikrofon", "2. Microphone")) {
            switch microphone {
            case .granted:
                Label(L("Povolený", "Allowed"), systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .denied:
                Button(L("Povolit v Nastavení", "Allow in Settings"), action: openSettings)
            default:
                Button(L("Povolit mikrofon", "Allow microphone")) {
                    AVAudioApplication.requestRecordPermission { _ in
                        DispatchQueue.main.async { microphone = AVAudioApplication.shared.recordPermission }
                    }
                }
            }
        }
    }

    private var keyboardSection: some View {
        Section {
            Text(L("Nastavení, Obecné, Klávesnice, Klávesnice, Přidat novou klávesnici, Diktuj. Pak na ni klepni a zapni Povolit plný přístup.",
                   "Settings, General, Keyboard, Keyboards, Add New Keyboard, Diktuj. Then tap it and turn on Allow Full Access."))
            Button(L("Otevřít Nastavení", "Open Settings"), action: openSettings)
        } header: {
            Text(L("3. Klávesnice", "3. Keyboard"))
        } footer: {
            Text(L("Plný přístup je nutný kvůli mikrofonu a internetu. Diktuj posílá jen zvuk, který nadiktuješ.",
                   "Full Access is needed for the microphone and internet. Diktuj only sends the audio you dictate."))
        }
    }

    private var testSection: some View {
        Section(L("4. Zkouška", "4. Try it")) {
            TextField(L("Klepni sem a přepni glóbusem na Diktuj", "Tap here and switch to Diktuj with the globe"),
                      text: $testText, axis: .vertical)
                .lineLimit(3...10)
        }
    }

    private var settingsSection: some View {
        Section {
            Picker(L("Jazyk diktování", "Dictation language"), selection: $language) {
                Text("Čeština").tag("cs")
                Text("English").tag("en")
                Text("Slovenčina").tag("sk")
                Text(L("Poznat sám", "Detect")).tag("auto")
            }
            Picker(L("Jazyk aplikace", "App language"), selection: $interface) {
                Text(L("Podle systému", "System")).tag("system")
                Text("Čeština").tag("cs")
                Text("English").tag("en")
            }
            Picker(L("Přepis", "Transcription"), selection: $model) {
                Text(L("Přesnější", "More accurate")).tag("whisper-large-v3")
                Text(L("Rychlejší", "Faster")).tag("whisper-large-v3-turbo")
            }
            Toggle(L("Nahrávat hned po přepnutí", "Record right after switching"), isOn: $autoStart)
            Toggle(L("Po vložení přepnout klávesnici", "Switch keyboard after inserting"), isOn: $returnAfter)
        } header: {
            Text(L("Nastavení", "Settings"))
        } footer: {
            if SharedStore.groupID == nil {
                Text(L("Podpis aplikace nedovolil sdílení dat, klávesnice proto používá výchozí nastavení.",
                       "The app signature did not allow data sharing, so the keyboard uses default settings."))
            }
        }
    }

    private var trimmedKey: String { keyInput.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveKey() {
        switch SharedStore.saveKey(trimmedKey) {
        case .shared:
            keyMessage = ""
            needsHandover = false
        case .localOnly:
            needsHandover = true
            keyMessage = L("Klíč je uložený jen v aplikaci. Předej ho klávesnici tlačítkem výše.",
                           "The key is saved only in the app. Hand it to the keyboard with the button above.")
        case .failed:
            keyMessage = L("Klíč se nepodařilo uložit.", "The key could not be saved.")
            return
        }
        keyInput = ""
        hasKey = true
    }

    private func handOverKey() {
        guard let key = SharedStore.loadKey() else { return }
        UIPasteboard.general.setItems(
            [[UTType.utf8PlainText.identifier: SharedStore.pasteboardPrefix + key]],
            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
        keyMessage = L("Do dvou minut přepni na klávesnici Diktuj a klepni na mikrofon. Klíč si převezme a schránku smaže.",
                       "Within two minutes switch to the Diktuj keyboard and tap the microphone. It takes the key and clears the clipboard.")
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
}
