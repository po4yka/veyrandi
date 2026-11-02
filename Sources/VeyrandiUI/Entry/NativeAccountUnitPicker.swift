#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// Keeps the selected account readable when the native menu value would use an ellipsis.
    struct NativeAccountUnitPicker: View {
        let title: LocalizedStringKey
        let placeholder: LocalizedStringKey
        @Binding var selection: ScopedReference<AccountUnit>?
        let units: [AccountUnit]
        let unitLabel: (AccountUnit) -> String

        var body: some View {
            Menu {
                Picker(selection: $selection) {
                    Text.shell(placeholder).tag(Optional<ScopedReference<AccountUnit>>.none)
                    if let selection, !units.contains(where: { $0.id == selection.id }) {
                        Text.shell("Unavailable account").tag(Optional(selection)).disabled(true)
                    }
                    ForEach(units, id: \.id) { unit in
                        Text(verbatim: unitLabel(unit))
                            .tag(Optional(ScopedReference<AccountUnit>(spaceID: unit.metadata.spaceID, id: unit.id)))
                    }
                } label: {
                    Text.shell(title)
                }
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell(title).foregroundStyle(Color.primary)
                    HStack(alignment: .firstTextBaseline) {
                        selectedLabel.fixedSize(horizontal: false, vertical: true)
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
                    }
                    .foregroundStyle(Color.accentColor)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
        }

        @ViewBuilder private var selectedLabel: some View {
            if let selection {
                if let unit = units.first(where: { $0.id == selection.id }) {
                    Text(verbatim: unitLabel(unit))
                } else {
                    Text.shell("Unavailable account")
                }
            } else {
                Text.shell(placeholder)
            }
        }
    }
#endif
