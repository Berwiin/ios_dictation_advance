import SwiftUI

/// Výběr jazyka diktování: hlavní jazyky nahoře, pod nimi všechny ostatní.
struct LanguagePicker: View {
    let title: String
    @Binding var selection: String

    private var others: [String] {
        Languages.others.sorted { Languages.name($0).localizedStandardCompare(Languages.name($1)) == .orderedAscending }
    }

    #if os(iOS)
    @State private var search = ""

    var body: some View {
        NavigationLink {
            List {
                if search.isEmpty { row(Languages.auto) }
                section(L("Hlavní jazyky", "Main languages"), Languages.main)
                section(L("Další jazyky", "Other languages"), others)
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        } label: {
            LabeledContent(title, value: Languages.name(selection))
        }
    }

    @ViewBuilder
    private func section(_ header: String, _ codes: [String]) -> some View {
        let visible = codes.filter { code in
            search.isEmpty || [Languages.name(code), Languages.ownName(code), code]
                .contains { $0.localizedStandardContains(search) }
        }
        if !visible.isEmpty {
            Section(header) { ForEach(visible, id: \.self) { row($0) } }
        }
    }

    private func row(_ code: String) -> some View {
        Button {
            selection = code
        } label: {
            HStack {
                Text(Languages.name(code)).foregroundStyle(Color.primary)
                Spacer()
                if selection == code { Image(systemName: "checkmark") }
            }
        }
        .accessibilityAddTraits(selection == code ? .isSelected : [])
    }
    #else
    var body: some View {
        Picker(title, selection: $selection) {
            Text(Languages.name(Languages.auto)).tag(Languages.auto)
            Section(L("Hlavní jazyky", "Main languages")) {
                ForEach(Languages.main, id: \.self) { Text(Languages.name($0)).tag($0) }
            }
            Section(L("Další jazyky", "Other languages")) {
                ForEach(others, id: \.self) { Text(Languages.name($0)).tag($0) }
            }
        }
    }
    #endif
}

/// Výběr jazyka samotné aplikace.
struct InterfacePicker: View {
    @Binding var selection: String

    var body: some View {
        Picker(L("Jazyk aplikace", "App language"), selection: $selection) {
            Text(L("Podle systému", "System")).tag("system")
            ForEach(Languages.main, id: \.self) { Text(Languages.ownName($0)).tag($0) }
        }
    }
}
