import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCatalog: View {
    let ledger: MacLedger
    let use: ((MacWindowEntries.Intent) async -> Bool)?
    let close: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var kind = Kind.template
    @State private var selection: UUID?
    @State private var editing: Editing?
    @State private var failed = false
    @State private var working = false
    @State private var sort = [KeyPathComparator(\Item.name)]

    enum Kind: CaseIterable {
        case template, category, tag, payee, rule
        var label: LocalizedStringKey {
            switch self {
            case .template: "Templates"
            case .category: "Categories"
            case .tag: "Tags"
            case .payee: "Payees"
            case .rule: "Rules"
            }
        }
        var empty: LocalizedStringKey {
            switch self {
            case .template: "No templates"
            case .category: "No categories"
            case .tag: "No tags"
            case .payee: "No payees"
            case .rule: "No rules"
            }
        }
    }

    struct Item: Identifiable {
        let id: UUID
        let name: String
        let archived: Bool
        let route: NativeCatalogEditorRoute?
        let rule: ClassificationRule?
        var category: VeyrandiCore.Category?
    }

    private struct Editing: Identifiable {
        let id = UUID()
        let source: FinancialEngineRead
        let item: Item
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Picker("Catalog", selection: $kind) {
                    ForEach(Kind.allCases, id: \.self) { Text($0.label).tag($0) }
                }.pickerStyle(.segmented).labelsHidden().disabled(editing != nil)
                Spacer()
                Button("Close", action: close).disabled(editing != nil)
            }
            if let read = ledger.read {
                HSplitView {
                    collection(read)
                        .frame(minWidth: 240, idealWidth: 360)
                        .disabled(editing != nil)
                    if let editing {
                        MacCatalogEditor(ledger: ledger, source: editing.source, item: editing.item) {
                            self.editing = nil; selection = nil
                        }.id(editing.id)
                    } else {
                        detail(read)
                    }
                }
                .opacity(hidden ? 0 : 1).accessibilityHidden(hidden).disabled(hidden)
                .overlay {
                    if hidden { ContentUnavailableView("Amounts hidden", systemImage: "eye.slash") }
                }
            }
        }
        .padding().disabled(working || ledger.busy)
        .onChange(of: kind) {
            selection = nil; failed = false
        }
        .onChange(of: ledger.pendingEntry?.operationID) { _, operation in if operation != nil { close() } }
    }

    private func collection(_ read: FinancialEngineRead) -> some View {
        VStack(alignment: .leading) {
            let rows = items(read.ledger)
            Table(rows.sorted(using: sort), selection: $selection, sortOrder: $sort) {
                TableColumn("Name", value: \.name) { item in
                    if let category = item.category {
                        Label {
                            Text(verbatim: item.name)
                        } icon: {
                            Image(category.icon.rawValue, bundle: .presentation)
                                .foregroundStyle(Lumen.category(category.color))
                        }
                    } else {
                        Text(verbatim: item.name)
                    }
                }
                TableColumn("Status") { item in
                    Text(item.archived ? LocalizedStringKey("Archived") : "Active")
                }.width(90)
            }.alternatingRowBackgrounds(.disabled)
                .overlay { if rows.isEmpty { ContentUnavailableView(kind.empty, systemImage: "tray") } }
            Button("Create", systemImage: "plus") {
                editing = Editing(source: read, item: newItem())
            }.disabled(!ledger.canSave)
        }.padding(.trailing, 8)
    }

    private func detail(_ read: FinancialEngineRead) -> some View {
        Form {
            if let item = items(read.ledger).first(where: { $0.id == selection }) {
                Section {
                    Text(verbatim: item.name).font(Font.allo(.body, weight: .medium))
                    if let template = item.route?.template {
                        if let amount = template.candidate.amount { LumenMoneyText(money: amount, size: .row) }
                        if let note = template.details.note { Text(verbatim: note) }
                        if use != nil {
                            Button("Use template") { open(.template(template)) }.disabled(
                                item.archived || !ledger.canSave)
                        }
                    }
                    Button("Edit") { editing = Editing(source: read, item: item) }.disabled(!ledger.canSave)
                }
            }
            if kind == .template, use != nil { recent(read.ledger) }
            if failed { Text("Could not open the draft. Try again.") }
        }.formStyle(.grouped).frame(minWidth: 300)
            .overlay {
                if selection == nil, !(kind == .template && use != nil) {
                    Text("Select an item, or create one.").foregroundStyle(.secondary)
                }
            }
    }

    @ViewBuilder private func recent(_ book: LedgerBook) -> some View {
        if let day = MacFinancialDateText.localDay(Date()) {
            let result = Result { try NativeEntryRecentOperation.recent(in: book, asOf: day) }
            switch result {
            case .success(let operations):
                if !operations.isEmpty {
                    Section("Repeat recent") {
                        ForEach(operations, id: \.event.id) { operation in
                            Button {
                                open(.recent(operation))
                            } label: {
                                HStack {
                                    Text(
                                        verbatim: operation.event.content.note
                                            ?? MacTransaction.name(operation.kind.purpose, locale: locale))
                                    Spacer()
                                    LumenMoneyText(money: operation.amount, size: .row)
                                }
                            }.disabled(!ledger.canSave)
                        }
                    }
                }
            case .failure: Text("Could not load recent records.")
            }
        }
    }

    private func open(_ intent: MacWindowEntries.Intent) {
        guard let use, !working else { return }
        working = true
        Task {
            failed = !(await use(intent))
            working = false
        }
    }

    private func newItem() -> Item {
        let route: NativeCatalogEditorRoute? =
            switch kind {
            case .category: .init(category: nil, locale: locale)
            case .payee: .init(counterparty: nil, locale: locale)
            case .tag: .init(tag: nil, locale: locale)
            case .template: .init(template: nil, locale: locale)
            case .rule: nil
            }
        return Item(id: UUID(), name: "", archived: false, route: route, rule: nil)
    }
}

extension MacCatalog {
    fileprivate func items(_ book: LedgerBook) -> [Item] {
        let catalog = book.catalog
        func row(_ id: UUID, _ name: String, _ route: NativeCatalogEditorRoute) -> Item {
            .init(id: id, name: name, archived: route.metadata?.state == .archived, route: route, rule: nil)
        }
        switch kind {
        case .category:
            return catalog.categories.map { category in
                var item = row(category.id.rawValue, category.name, .init(category: category, locale: locale))
                item.category = category
                return item
            }
        case .tag: return catalog.tags.map { row($0.id.rawValue, $0.name, .init(tag: $0, locale: locale)) }
        case .payee:
            return catalog.counterparties.map { row($0.id.rawValue, $0.name, .init(counterparty: $0, locale: locale)) }
        case .template:
            return catalog.templates.map { row($0.id.rawValue, $0.name, .init(template: $0, locale: locale)) }
        case .rule:
            return catalog.rules.map { rule in
                let name = rule.conditions.map { condition -> String in
                    switch condition {
                    case .counterparty(let ref): catalog.counterparties.first { $0.id == ref.id }?.name ?? ""
                    case .account(let ref): book.accounts.first { $0.id == ref.id }?.name ?? ""
                    case .textContains(let text): text
                    case .currency(let currency): currency.code
                    case .purpose(let purpose): MacTransaction.name(purpose, locale: locale)
                    }
                }.joined(separator: " · ")
                return Item(
                    id: rule.id.rawValue, name: "\(rule.rank) · " + name,
                    archived: rule.metadata.state == .archived, route: nil, rule: rule)
            }
        }
    }
}
