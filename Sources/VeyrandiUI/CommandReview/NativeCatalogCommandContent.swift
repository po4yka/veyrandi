#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCatalogCommandContent: View {
        let operation: LedgerCommandOperation
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            switch operation {
            case .category(let value):
                item(value.name, metadata: value.metadata)
                LabeledContent {
                    Text.shell(
                        value.applicability == .both
                            ? "Income and expense" : value.applicability == .income ? "Income" : "Expense"
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Applies to")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let name = parentName(value) {
                        Text(verbatim: name)
                    } else {
                        Text.shell("No parent")
                    }
                } label: {
                    Text.shell("Parent category")
                }
            case .tag(let value): item(value.name, metadata: value.metadata)
            case .place(let value): item(value.name, metadata: value.metadata)
            case .counterparty(let value):
                item(value.name, metadata: value.metadata)
                ForEach(value.roles.sorted { $0.rawValue < $1.rawValue }, id: \.self) { Text.shell($0.nativeRoleTitle) }
            case .rule(let value): NativeRuleCommandContent(value: value)
            case .template(let value):
                item(value.name, metadata: value.metadata)
                NativeTemplateCommandContent(value: value)
            case .reorderCategories(let ids):
                ForEach(ids, id: \.self) { id in
                    if let value = ledger.book?.catalog.categories.first(where: { $0.id == id }) {
                        item(value.name, metadata: value.metadata)
                    }
                }
            case .reorderAccounts(let ids):
                ForEach(ids, id: \.self) { id in
                    if let value = ledger.book?.accounts.first(where: { $0.id == id }) {
                        item(value.name, metadata: value.metadata)
                    }
                }
            default: EmptyView()
            }
        }

        private func parentName(_ value: VeyrandiCore.Category) -> String? {
            guard let parent = value.parent else { return nil }
            return ledger.book?.catalog.categories.first(where: { $0.id == parent.id })?.name
        }

        private func item(_ name: String, metadata: RecordMetadata) -> some View {
            VStack(alignment: .leading) {
                if hidden { Text.shell("Amounts are hidden") } else { Text(verbatim: name) }
                Text.shell(metadata.state == .archived ? "Archived" : "Active")
            }
        }
    }
#endif
