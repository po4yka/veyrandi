#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryChoiceList: View {
        let categories: [VeyrandiCore.Category]
        let selection: ScopedReference<VeyrandiCore.Category>?
        let income: Bool
        let choose: (ScopedReference<VeyrandiCore.Category>?) -> Void
        @State private var search = ""
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            LumenList {
                NativeCategoryChoices(categories: categories, selection: selection, income: income, search: search) {
                    choose($0)
                    dismiss()
                }
            }
            .modifier(NativeCatalogSearch(query: $search, enabled: !categories.isEmpty))
            .navigationTitle(Text.shell("All categories"))
        }
    }

    struct NativeCatalogSearch: ViewModifier {
        @Binding var query: String
        @State private var enabled: Bool

        init(query: Binding<String>, enabled: Bool) {
            _query = query
            _enabled = State(initialValue: enabled)
        }

        func body(content: Content) -> some View {
            if enabled { content.searchable(text: $query, prompt: Text.shell("Search")) } else { content }
        }
    }

    struct NativeCategoryChoices: View {
        let categories: [VeyrandiCore.Category]
        let selection: ScopedReference<VeyrandiCore.Category>?
        let income: Bool
        let search: String
        let choose: (ScopedReference<VeyrandiCore.Category>?) -> Void
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeBookWritable) private var writable
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @State private var editor: NativeCatalogEditorRoute?
        @State private var created: EntityID<VeyrandiCore.Category>?

        var body: some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
                let matches = categories.filter { term.isEmpty || $0.name.containsInSearch(term) }
                if term.isEmpty { row(nil) }
                if matches.isEmpty, !term.isEmpty { Text.shell("No matching categories") }
                ForEach(matches.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }, id: \.id) {
                    row($0)
                }
                if writable {
                    Button {
                        var route = NativeCatalogEditorRoute(category: nil, locale: locale)
                        route.forIncome = income
                        route.suggestedName = term
                        created = .init(route.id)
                        editor = route
                    } label: {
                        Text.shell(income ? "New income category" : "New expense category")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.entry.category.new")
                    .sheet(item: $editor, onDismiss: selectCreated) { NativeCatalogEditor(route: $0) }
                }
            }
        }

        private func selectCreated() {
            guard let item = ledger.book?.catalog.categories.first(where: { $0.id == created }),
                item.applicability == .both || item.applicability == (income ? .income : .expense)
            else { return }
            choose(.init(spaceID: item.metadata.spaceID, id: item.id))
        }

        private func row(_ category: VeyrandiCore.Category?) -> some View {
            let reference = category.map {
                ScopedReference<VeyrandiCore.Category>(spaceID: $0.metadata.spaceID, id: $0.id)
            }
            return Button {
                choose(reference)
            } label: {
                HStack(spacing: 12) {
                    NativeEntityMark(identity: category.map { .of($0) } ?? .uncategorized)
                    if let category { Text(verbatim: category.name) } else { Text.shell("No category") }
                    Spacer()
                    if selection == reference { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selection == reference ? .isSelected : [])
            .accessibilityIdentifier("native.record.category.\(category?.name ?? "none")")
        }
    }
#endif
