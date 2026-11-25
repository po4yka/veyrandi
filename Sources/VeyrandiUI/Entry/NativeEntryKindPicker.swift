#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeEntryKindPicker: View {
        let entry: NativeEntrySession
        @Binding var planned: Bool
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

        var body: some View {
            if hidden {
                Menu {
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
                } label: {
                    Text.shell("Record type")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("native.entry.kind")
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
