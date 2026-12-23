import ServiceManagement
import SwiftUI

@main
struct DiktujMacApp: App {
    @StateObject private var dictation = Dictation()

    var body: some Scene {
        MenuBarExtra {
            PanelView(dictation: dictation)
        } label: {
            Image(systemName: icon)
        }
        .menuBarExtraStyle(.window)
    }

    private var icon: String {
        switch dictation.phase {
        case .idle: return "mic"
        case .recording: return "record.circle.fill"
        case .transcribing: return "ellipsis.circle"
        }
    }
}

struct PanelView: View {
    @ObservedObject var dictation: Dictation

    @AppStorage(SharedStore.Keys.interface) private var interface = "system"
    @AppStorage(SharedStore.Keys.firstLanguage) private var firstLanguage = SharedStore.defaultFirstLanguage
    @AppStorage(SharedStore.Keys.provider) private var provider = Provider.groq.rawValue
    @AppStorage("hotKey") private var hotKey = HotKey.Combo.controlOptionD.rawValue
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(spacing: 0) {
            header.padding(16)
            Form {
                KeyEditor(provider: Provider(rawValue: provider) ?? .groq) { _ in }
                    .id(provider + interface)
                settings
                Section { SupportCard() }
            }
            .formStyle(.grouped)
            Button(L("Ukončit Diktuj", "Quit Diktuj")) { NSApplication.shared.terminate(nil) }
                .padding(.bottom, 12)
        }
        .frame(width: 360, height: 620)
        .tint(.orange)
        .onAppear { dictation.refreshAccess() }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Button(action: dictation.buttonTapped) {
                Label(dictation.phase == .recording ? L("Ukončit", "Stop") : L("Diktovat", "Dictate"),
                      systemImage: dictation.phase == .recording ? "stop.fill" : "mic.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(dictation.phase == .transcribing)

            Text(dictation.status.isEmpty
                 ? L("Kdekoli podrž zkratku a mluv, nebo ji klepnutím zapni a vypni.",
                     "Hold the shortcut anywhere and speak, or tap it to start and stop.")
                 : dictation.status)
                .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)

            if !dictation.lastText.isEmpty {
                HStack(alignment: .top) {
                    Text(dictation.lastText).lineLimit(3).textSelection(.enabled)
                    Spacer()
                    Button(L("Kopírovat", "Copy"), action: dictation.copyLast)
                }
            }
            if !dictation.canPaste {
                Button(L("Povolit vkládání do aplikací (Zpřístupnění)", "Allow inserting into apps (Accessibility)"),
                       action: dictation.requestPasteAccess)
            }
        }
    }

    private var settings: some View {
        Section(L("Nastavení", "Settings")) {
            Picker(L("Přepisuje", "Transcribed by"), selection: $provider) {
                ForEach(Provider.allCases) { Text($0.name).tag($0.rawValue) }
            }
            LanguagePicker(title: L("Jazyk diktování", "Dictation language"), selection: $firstLanguage)
                .onChange(of: firstLanguage) { SharedStore.language = firstLanguage }
            Picker(L("Zkratka", "Shortcut"), selection: $hotKey) {
                ForEach(HotKey.Combo.allCases) { Text($0.title).tag($0.rawValue) }
            }
            .onChange(of: hotKey) { dictation.applyHotKey() }
            InterfacePicker(selection: $interface)
            Toggle(L("Spustit po přihlášení", "Launch at login"), isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) {
                    if launchAtLogin { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                }
        }
    }
}
