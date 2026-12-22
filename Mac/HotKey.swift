import Carbon.HIToolbox

/// Globální klávesová zkratka. Hlásí stisk i puštění a nepotřebuje žádné oprávnění.
@MainActor
final class HotKey {
    enum Combo: String, CaseIterable, Identifiable {
        case controlOptionD, optionSpace, controlOptionM, f5
        var id: String { rawValue }

        var title: String {
            switch self {
            case .controlOptionD: return "⌃⌥D"
            case .optionSpace: return "⌥Space"
            case .controlOptionM: return "⌃⌥M"
            case .f5: return "F5"
            }
        }

        fileprivate var keyCode: Int {
            switch self {
            case .controlOptionD: return kVK_ANSI_D
            case .optionSpace: return kVK_Space
            case .controlOptionM: return kVK_ANSI_M
            case .f5: return kVK_F5
            }
        }

        fileprivate var modifiers: Int {
            switch self {
            case .controlOptionD, .controlOptionM: return controlKey | optionKey
            case .optionSpace: return optionKey
            case .f5: return 0
            }
        }
    }

    static let shared = HotKey()

    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?
    private var reference: EventHotKeyRef?
    private var isInstalled = false

    /// Vrátí false, když zkratku už drží jiná aplikace.
    func register(_ combo: Combo) -> Bool {
        installHandler()
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
        let id = EventHotKeyID(signature: OSType(0x444B544A), id: 1)
        return RegisterEventHotKey(UInt32(combo.keyCode), UInt32(combo.modifiers), id,
                                   GetApplicationEventTarget(), 0, &reference) == noErr
    }

    private func installHandler() {
        guard !isInstalled else { return }
        isInstalled = true
        var events = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            let pressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            MainActor.assumeIsolated {
                if pressed { HotKey.shared.onPress?() } else { HotKey.shared.onRelease?() }
            }
            return noErr
        }, events.count, &events, nil, nil)
    }
}
