#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeAccountUnitPicker: View {
        let title: LocalizedStringKey
        let placeholder: LocalizedStringKey
        @Binding var selection: ScopedReference<AccountUnit>?
        let units: [AccountUnit]
        let unitLabel: (AccountUnit) -> String
        var inline = false

        var body: some View {
            Menu {
                Picker(selection: $selection) {
                    Text.shell(placeholder).tag(Optional<ScopedReference<AccountUnit>>.none)
                    if let selection, !units.contains(where: { $0.id == selection.id }) {
                        Text.shell("Unavailable account").tag(Optional(selection)).disabled(true)
                    }
                    ForEach(units, id: \.id) { unit in
                        Text(verbatim: menuLabel(unitLabel(unit)))
                            .tag(Optional(ScopedReference<AccountUnit>(spaceID: unit.metadata.spaceID, id: unit.id)))
                    }
                } label: {
                    Text.shell(title)
                }
                .pickerStyle(.inline)
            } label: {
                ViewThatFits(in: .horizontal) {
                    if inline {
                        HStack {
                            Text.shell(title).foregroundStyle(Color.primary)
                            Spacer()
                            value
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text.shell(title).foregroundStyle(Color.primary)
                        value
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
        }

        private func menuLabel(_ label: String) -> String {
            label.count > 56 ? "\(label.prefix(28))…\(label.suffix(25))" : label
        }

        private var value: some View {
            HStack(alignment: .firstTextBaseline) {
                selectedLabel.fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
            }
            .foregroundStyle(Color.accentColor)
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
