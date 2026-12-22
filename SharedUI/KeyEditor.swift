import SwiftUI

/// Vložení nebo smazání klíče jedné služby.
struct KeyEditor: View {
    let provider: Provider
    var onChange: (SharedStore.SaveResult?) -> Void

    @State private var input = ""
    @State private var hasKey: Bool
    @State private var failed = false

    init(provider: Provider, onChange: @escaping (SharedStore.SaveResult?) -> Void) {
        self.provider = provider
        self.onChange = onChange
        _hasKey = State(initialValue: SharedStore.loadKey(provider) != nil)
    }

    private var trimmed: String { input.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Section {
            if hasKey {
                Label(L("Klíč je uložený", "Key saved"), systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Button(L("Smazat klíč", "Delete key"), role: .destructive) {
                    SharedStore.deleteKey(provider)
                    hasKey = false
                    onChange(nil)
                }
            } else {
                Link(L("Vytvořit klíč zdarma", "Create a free key"), destination: provider.keyURL)
                SecureField(L("API klíč", "API key"), text: $input)
                    .autocorrectionDisabled()
                Button(L("Uložit do Klíčenky", "Save to Keychain"), action: save)
                    .disabled(trimmed.isEmpty)
                if failed {
                    Text(L("Klíč se nepodařilo uložit.", "The key could not be saved.")).foregroundStyle(.red)
                }
            }
        } footer: {
            Text(provider.freeAllowance).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func save() {
        let result = SharedStore.saveKey(trimmed, for: provider)
        failed = result == .failed
        guard !failed else { return }
        input = ""
        hasKey = true
        onChange(result)
    }
}
