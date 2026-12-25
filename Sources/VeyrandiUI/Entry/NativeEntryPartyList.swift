#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryPartyList: View {
        let entry: NativeEntrySession
        let income: Bool
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.locale) private var locale
        @State private var editor: NativeCatalogEditorRoute?
        @State private var created: EntityID<Counterparty>?
        @State private var search = ""

        private var parties: [Counterparty] {
            (entry.book?.catalog.counterparties ?? []).filter {
                $0.metadata.state.isActive || $0.id == entry.draft?.counterparty?.id
            }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        var body: some View {
            LumenList {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
                    if term.isEmpty { row(nil) }
                    ForEach(parties.filter { term.isEmpty || $0.name.containsInSearch(term) }, id: \.id) {
                        row($0)
                    }
                    if writable {
                        Button {
                            var route = NativeCatalogEditorRoute(counterparty: nil, locale: locale)
                            route.forIncome = income
                            route.suggestedName = term
                            created = .init(route.id)
                            editor = route
                        } label: {
                            Text.shell(income ? "New payer" : "New payee")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.entry.payee.new")
                    }
                }
            }
            .modifier(NativeCatalogSearch(query: $search, enabled: !parties.isEmpty))
            .navigationTitle(Text.shell(income ? "Payer" : "Payee"))
            .sheet(
                item: $editor,
                onDismiss: {
                    if let item = parties.first(where: { $0.id == created }) { choose(item) }
                }, content: { NativeCatalogEditor(route: $0) }
            )
        }

        private func choose(_ item: Counterparty?) {
            entry.updateInput { $0.counterparty = item.map { .init(spaceID: $0.metadata.spaceID, id: $0.id) } }
            dismiss()
        }

        private func row(_ item: Counterparty?) -> some View {
            let selected = entry.draft?.counterparty?.id == item?.id
            return Button {
                choose(item)
            } label: {
                HStack {
                    if let item { Text(verbatim: item.name) } else { Text.shell("Not set") }
                    Spacer()
                    if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }
#endif
