import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase

    @State private var savedKeys = Provider.withKey
    @State private var needsHandover = SharedStore.groupID == nil
    @State private var keyMessage = ""
    @State private var microphone = AVAudioApplication.shared.recordPermission
    @State private var testText = ""

    @AppStorage(SharedStore.Keys.interface, store: SharedStore.defaults) private var interface = "system"
    @AppStorage(SharedStore.Keys.firstLanguage, store: SharedStore.defaults) private var firstLanguage = SharedStore.defaultFirstLanguage
    @AppStorage(SharedStore.Keys.secondLanguage, store: SharedStore.defaults) private var secondLanguage = SharedStore.defaultSecondLanguage
    @AppStorage(SharedStore.Keys.provider, store: SharedStore.defaults) private var provider = Provider.groq.rawValue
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
                Section { SupportCard() }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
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
            ForEach(Provider.allCases) { item in
                NavigationLink {
                    Form {
                        KeyEditor(provider: item) { result in
                            savedKeys = Provider.withKey
                            if result == .localOnly { needsHandover = true }
                        }
                    }
                    .navigationTitle(item.name)
                    .navigationBarTitleDisplayMode(.inline)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(item.name)
                            Spacer()
                            if savedKeys.contains(item) {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                    .accessibilityLabel(L("Klíč je uložený", "Key saved"))
                            }
                        }
                        Text(item.freeAllowance).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            if needsHandover, !savedKeys.isEmpty {
                Button(L("Předat klíče klávesnici přes schránku", "Hand the keys to the keyboard via clipboard"),
                       action: handOverKeys)
            }
            if !keyMessage.isEmpty {
                Text(keyMessage).font(.footnote).foregroundStyle(.secondary)
            }
        } header: {
            Text(L("1. Bezplatné přepisy", "1. Free transcription"))
        } footer: {
            Text(L("Stačí jeden klíč. S více klíči se při chybě nebo vyčerpaném limitu použije další služba, které se pak pošle tatáž nahrávka.",
                   "One key is enough. With more keys, the next service gets the same recording when one fails or runs out."))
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
            LanguagePicker(title: L("Jazyk diktování", "Dictation language"), selection: $firstLanguage)
                .onChange(of: firstLanguage) { SharedStore.language = firstLanguage }
            LanguagePicker(title: L("Druhý jazyk", "Second language"), selection: $secondLanguage)
            InterfacePicker(selection: $interface)
            Picker(L("Přepisuje", "Transcribed by"), selection: $provider) {
                ForEach(Provider.allCases) { Text($0.name).tag($0.rawValue) }
            }
            Toggle(L("Nahrávat hned po přepnutí", "Record right after switching"), isOn: $autoStart)
            Toggle(L("Po vložení přepnout klávesnici", "Switch keyboard after inserting"), isOn: $returnAfter)
        } header: {
            Text(L("Nastavení", "Settings"))
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                Text(L("Tlačítko vpravo nahoře na klávesnici přepíná první jazyk, druhý jazyk a automatické rozpoznání.",
                       "The button at the top right of the keyboard switches between the first language, the second one and detection."))
                Text(L("Jestli jazyk funguje a jak dobře, záleží na službě, ke které máš klíč.",
                       "Whether a language works, and how well, depends on the service your key belongs to."))
                if SharedStore.groupID == nil {
                    Text(L("Podpis aplikace nedovolil sdílení dat, klávesnice proto používá výchozí nastavení.",
                           "The app signature did not allow data sharing, so the keyboard uses default settings."))
                }
            }
        }
    }

    private func handOverKeys() {
        var keys: [String: String] = [:]
        for item in Provider.allCases { keys[item.rawValue] = SharedStore.loadKey(item) }
        guard let data = try? JSONEncoder().encode(keys), let json = String(data: data, encoding: .utf8) else { return }
        UIPasteboard.general.setItems(
            [[UTType.utf8PlainText.identifier: SharedStore.pasteboardPrefix + json]],
            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
        keyMessage = L("Do dvou minut přepni na klávesnici Diktuj a klepni na mikrofon. Klíče si převezme a schránku smaže.",
                       "Within two minutes switch to the Diktuj keyboard and tap the microphone. It takes the keys and clears the clipboard.")
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
}
