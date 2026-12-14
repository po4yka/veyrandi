#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeEntryKindPicker: View {
        let entry: NativeEntrySession
        @Binding var planned: Bool
        var showsDirections = false
        @Environment(\.amountsHidden) private var hidden

        private var isNew: Bool { entry.draft?.original == nil }
        private var kinds: [NativeEntryKind] {
            isNew ? NativeEntryKind.allCases : NativeEntryKind.allCases.filter { $0 != .refund }
        }

        private var selection: Binding<NativeEntryKind?> {
            Binding(
                get: { entry.draft?.kind ?? .expense },
                set: { kind in
                    if let kind { entry.updateInput { $0.kind = kind } } else { planned = true }
                })
        }

        @ViewBuilder private func actions(_ kinds: [NativeEntryKind]) -> some View {
            ForEach(kinds, id: \.self) { kind in
                Button {
                    selection.wrappedValue = kind
                } label: {
                    Text.shell(LocalizedStringKey(kind.rawValue.capitalized))
                }
            }
            if isNew {
                Button {
                    planned = true
                } label: {
                    Text.shell("Planned payment")
                }
            }
        }

        private var directions: some View {
            HStack(spacing: 8) {
                Picker(selection: selection) {
                    Text.shell("Expense").tag(Optional(NativeEntryKind.expense))
                    Text.shell("Income").tag(Optional(NativeEntryKind.income))
                } label: {
                    Text.shell("Record type")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("native.entry.direction")
                Menu {
                    actions(kinds.filter { $0 != .expense && $0 != .income })
                } label: {
                    Text.shell("More").fixedSize()
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.entry.kind")
            }
        }

        var body: some View {
            if hidden {
                Menu {
                    actions(kinds)
                } label: {
                    Text.shell("Record type")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("native.entry.kind")
            } else if showsDirections, entry.draft?.kind == .expense || entry.draft?.kind == .income {
                directions
            } else {
                Picker(selection: selection) {
                    ForEach(kinds, id: \.self) { kind in
                        Text.shell(LocalizedStringKey(kind.rawValue.capitalized)).tag(Optional(kind))
                    }
                    if isNew {
                        Text.shell("Planned payment").tag(NativeEntryKind?.none)
                    }
                } label: {
                    Text.shell("Record type")
                }
                .accessibilityIdentifier("native.entry.kind")
            }
        }
    }
#endif
