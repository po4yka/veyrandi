import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCatalogEditor: View {
    let ledger: MacLedger
    let source: FinancialEngineRead
    let item: MacCatalog.Item
    let close: () -> Void
    @State private var input: NativeCatalogEditorValues?
    @State private var rule: NativeRuleEditorValues
    @State private var command: LedgerCommand?
    @State private var failed = false
    private var book: LedgerBook { source.ledger }

    init(ledger: MacLedger, source: FinancialEngineRead, item: MacCatalog.Item, close: @escaping () -> Void) {
        self.ledger = ledger
        self.source = source
        self.item = item
        self.close = close
        _input = State(initialValue: item.route.map(NativeCatalogEditorValues.init(route:)))
        _rule = State(initialValue: NativeRuleEditorValues(item.rule))
    }

    var body: some View {
        VStack {
            Form {
                Group {
                    if let fields = Binding($input), let route = item.route {
                        catalog(fields, route: route)
                    } else {
                        MacRuleFields(input: $rule, book: book, existing: item.rule != nil)
                    }
                }.disabled(command != nil)
                if source.basis != ledger.read?.basis { Text("The book changed. Reopen the editor.") }
                if failed { Text("Check the fields and try again.") }
            }.formStyle(.grouped)
            HStack {
                Button("Cancel", action: close).keyboardShortcut(.cancelAction)
                Spacer()
                if let command {
                    Button("Edit") {
                        self.command = nil; failed = false
                    }
                    Button("Save") { save(command) }
                        .disabled(!ledger.canSave || source.basis != ledger.read?.basis)
                } else {
                    Button("Review changes") { prepare() }
                        .disabled(!ledger.canSave || source.basis != ledger.read?.basis)
                }
            }.padding()
        }.frame(minWidth: 305)
    }

    @ViewBuilder private func catalog(_ fields: Binding<NativeCatalogEditorValues>, route: NativeCatalogEditorRoute)
        -> some View
    {
        Section {
            TextField("Name", text: fields.name)
            if route.metadata != nil { Toggle("Archived", isOn: fields.archived) }
        } header: {
            Text(route.title)
        }
        switch route.kind {
        case .category: category(fields, route: route)
        case .tag: EmptyView()
        case .payee:
            Section("Roles") {
                Toggle("Merchant", isOn: fields.roles[includes: .merchant])
                Toggle("Recipient", isOn: fields.roles[includes: .recipient])
                Toggle("Person", isOn: fields.roles[includes: .person])
            }
        case .template: template(fields.template)
        }
    }

    private func category(_ fields: Binding<NativeCatalogEditorValues>, route: NativeCatalogEditorRoute) -> some View {
        Section {
            Picker("Record type", selection: fields.applicability) {
                Text("Expense").tag(CategoryApplicability.expense)
                Text("Income").tag(CategoryApplicability.income)
                Text("Both").tag(CategoryApplicability.both)
            }
            Picker("Parent category", selection: fields.parent) {
                Text("None").tag(ScopedReference<VeyrandiCore.Category>?.none)
                ForEach(
                    book.catalog.categories.filter {
                        $0.id != route.category?.id && $0.parent == nil
                            && ($0.metadata.state.isActive || $0.id == fields.wrappedValue.parent?.id)
                    }, id: \.id
                ) { parent in
                    Text(verbatim: parent.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: parent.id)))
                }
            }
            Picker("Icon", selection: fields.icon) {
                ForEach(CategoryIcon.allCases, id: \.self) { icon in
                    Label {
                        Text(icon.nativeTitle)
                    } icon: {
                        Image(icon.rawValue, bundle: .presentation)
                    }.tag(icon)
                }
            }
            Picker("Color", selection: fields.color) {
                Text("Automatic").tag(CategoryColor?.none)
                ForEach(CategoryColor.allCases, id: \.self) { color in
                    Label {
                        Text(color.nativeTitle)
                    } icon: {
                        Image(systemName: "circle.fill").foregroundStyle(Lumen.category(color))
                    }.tag(Optional(color))
                }
            }
        }
    }

    @ViewBuilder private func template(_ fields: Binding<NativeTemplateEditorValues>) -> some View {
        let income = fields.wrappedValue.kind == .income
        Section {
            Picker("Record type", selection: fields.kind) {
                Text("Expense").tag(NativeEntryKind.expense)
                Text("Income").tag(NativeEntryKind.income)
            }.onChange(of: income) { fields.wrappedValue.category = nil }
            MacCatalogUnit(
                book: book,
                selection: Binding(
                    get: { fields.wrappedValue.account },
                    set: { fields.wrappedValue.selectAccount($0, in: book) }))
            Picker(
                "Currency",
                selection: Binding(
                    get: { fields.wrappedValue.currency }, set: { fields.wrappedValue.selectCurrency($0) })
            ) {
                Text("None").tag(Currency?.none)
                ForEach(Currency.supportedCodes, id: \.self) { code in
                    Text(verbatim: code).tag(Currency(isoCode: code))
                }
            }.disabled(fields.wrappedValue.account != nil)
            TextField("Amount", text: fields.amount)
            TextField("Note", text: fields.note)
            MacCatalogLinks(book: book, income: income, category: fields.category, tags: fields.tags)
        }
    }

    private func prepare() {
        guard let device = ledger.session?.deviceID, ledger.read?.basis == source.basis else { failed = true; return }
        let instant = Date()
        do {
            if let route = item.route, let input {
                command = try input.command(
                    route: route, source: source, deviceID: device, at: instant, operationID: UUID())
            } else {
                let value = try rule.rule(id: .init(item.id), in: book, at: instant)
                command = try NativeRulePreparation.prepare(
                    value, read: source, deviceID: device, at: instant, operationID: UUID())
            }
            failed = false
        } catch { failed = true }
    }

    private func save(_ command: LedgerCommand) {
        Task {
            failed = !(await ledger.apply(in: source) { _, _ in command })
            if !failed { close() }
        }
    }
}
