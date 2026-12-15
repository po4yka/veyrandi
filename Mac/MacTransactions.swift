import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacTransaction: Identifiable {
    let event: LedgerEvent
    var id: EntityID<LedgerEvent> { event.id }
    var date: FinancialDate { event.dates.financialDate }
    let title: String
    let category: String
    let account: String
    let mark: NativeEntityIdentity
    let amounts: [Money]
    let kind: String
    var order: AmountOrder { AmountOrder(money: amounts.first) }

    struct AmountOrder: Comparable {
        let money: Money?
        static func < (lhs: Self, rhs: Self) -> Bool {
            guard let left = lhs.money, let right = rhs.money else { return lhs.money == nil && rhs.money != nil }
            if left.currency == right.currency { return left.amount < right.amount }
            return left.currency.code < right.currency.code
        }
    }

    init(_ event: LedgerEvent, book: LedgerBook, names: MacJournalNames) {
        self.event = event
        let component = event.components.first { $0.purpose != .fee } ?? event.components.first
        kind = Self.name(component?.purpose)
        let payee = book.catalog.counterparties.first { $0.id == component?.counterparty?.id }?.name
        title = payee ?? event.content.note ?? kind
        let categories = event.content.classifications.compactMap { $0.category.flatMap { names.categories[$0.id] } }
        category = Set(categories).sorted().joined(separator: ", ")
        let accounts = event.movements.compactMap { names.accounts[$0.accountUnit.id] }
        account = Set(accounts).sorted().joined(separator: ", ")
        mark = .record(event, in: book)
        amounts =
            JournalAmounts.expenses(in: event.components)
            + event.components.filter { $0.purpose != .expense }.flatMap { item -> [Money] in
                let movements = event.movements.filter { $0.component.id == item.id }
                if item.purpose == .transferPrincipal { return movements.map(\.amount) }
                return [movements.first?.amount.isNegative == true ? item.amount.negated() : item.amount]
            }
    }

    static func name(_ purpose: ComponentPurpose?) -> String {
        switch purpose {
        case .income: String(localized: "Income")
        case .expense: String(localized: "Expense")
        case .transferPrincipal: String(localized: "Transfer")
        case .refund: String(localized: "Refund")
        case .fee: String(localized: "Fee")
        case .interest: String(localized: "Interest")
        case .reconciliation: String(localized: "Reconciliation")
        default: capitalName(purpose)
        }
    }

    private static func capitalName(_ purpose: ComponentPurpose?) -> String {
        switch purpose {
        case .debtPrincipal: String(localized: "Debt")
        case .assetPrincipal: String(localized: "Asset")
        case .depositExposure, .depositReturn, .retainedDeposit: String(localized: "Deposit")
        default: String(localized: "Record")
        }
    }
}

struct MacTransactionAmounts: View {
    let row: MacTransaction
    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            ForEach(Array(row.amounts.enumerated()), id: \.offset) { _, money in
                LumenMoneyText(money: money, size: .row, signed: true)
            }
        }
    }
}

struct MacTransactions: View {
    let read: FinancialEngineRead
    @Binding var query: NativeTransactionQuery
    @Binding var selection: Set<EntityID<LedgerEvent>>
    let edit: (LedgerEvent) -> Void
    let editable: Bool
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @State private var sort = [KeyPathComparator(\MacTransaction.date, order: .reverse)]
    @State private var results: NativeTransactionResults?
    @SceneStorage("transactionColumns") private var columns: TableColumnCustomization<MacTransaction>
    @SceneStorage("transactionsMonth") private var monthKey = 0
    @State private var failed = false

    private struct Request: Hashable {
        let basis: CalculationReadBasis
        let query: NativeTransactionQuery
        let locale: Locale
        let hidden: Bool
        let date: FinancialDate?
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let today = MacFinancialDateText.localDay(context.date)
            let month =
                NativeStoryMonth.ifValid(year: monthKey / 100, month: monthKey % 100)
                ?? today.map(NativeStoryMonth.init(containing:))
            let request = Request(
                basis: read.basis, query: scope(month), locale: locale, hidden: hidden, date: today)
            page(month)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding()
                .task(id: request) {
                    guard let day = request.date else { failed = true; results = nil; return }
                    let found = await request.query.search(
                        book: read.ledger, locale: request.locale,
                        hidden: request.hidden, today: day, lifeTime: nil)
                    guard !Task.isCancelled else { return }
                    results = found
                    failed = found == nil
                    if let day = query.day, found?.days.contains(where: { $0.date == day }) != true { query.day = nil }
                    selection.formIntersection(visibleDays(found).flatMap { $0.records.map(\.id) })
                }
        }
        .onChange(of: hidden) {
            if hidden {
                sort = [KeyPathComparator(\MacTransaction.date, order: .reverse)]
                query.remove(.amount)
                if query.isAmountLookup { query.text = "" }
            }
        }
        .onChange(of: query.day) { _, _ in
            selection.formIntersection(visibleDays(results).flatMap { $0.records.map(\.id) })
        }
        .navigationTitle("Transactions")
    }

    private func scope(_ month: NativeStoryMonth?) -> NativeTransactionQuery {
        var scoped = query
        scoped.day = nil
        return scoped.scoped(to: monthKey == 0 ? nil : month?.periodIfAvailable, searching: false)
    }

    private func visibleDays(_ results: NativeTransactionResults?) -> [NativeTransactionDay] {
        let days = results?.days ?? []
        guard let day = query.day else { return days }
        return days.filter { $0.date == day }
    }

    private func page(_ month: NativeStoryMonth?) -> some View {
        VStack(spacing: 12) {
            if let month {
                dateControls(month)
            }
            if let results, !results.days.isEmpty {
                let days = visibleDays(results)
                HStack {
                    totals(query.day == nil ? results.totals : days.first?.totals ?? results.totals)
                    LabeledContent("Records", value: days.reduce(0) { $0 + $1.records.count }.formatted()).fixedSize()
                }
                if !hidden, let month,
                    monthKey != 0 || results.days.allSatisfy({ NativeStoryMonth(containing: $0.date) == month })
                {
                    MacDayLine(month: month, results: results, selection: $query.day)
                }
                table(days)
            } else if failed {
                ContentUnavailableView("Transactions unavailable", systemImage: "exclamationmark.triangle")
            } else if results != nil {
                ContentUnavailableView {
                    Label("No transactions", systemImage: "list.bullet")
                } actions: {
                    if monthKey != 0 || !query.text.isEmpty || !query.appliedFilters(amountsHidden: hidden).isEmpty {
                        Button("Clear filters") {
                            query = .init(); monthKey = 0
                        }
                    }
                }
            } else {
                ProgressView("Loading transactions")
            }
        }
    }
}

extension MacTransactions {
    private func dateControls(_ month: NativeStoryMonth) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                MacMonthPicker(month: month, key: $monthKey, day: $query.day)
                Toggle(
                    "All dates",
                    isOn: Binding(
                        get: { monthKey == 0 },
                        set: { all in
                            monthKey = all ? 0 : month.year * 100 + month.month
                            query.day = nil
                        }))
                Spacer()
                filters
            }
            VStack(alignment: .leading) {
                MacMonthPicker(month: month, key: $monthKey, day: $query.day)
                filters
            }
        }
    }

    private var filters: some View {
        HStack {
            Picker("Record type", selection: $query.purpose) {
                Text("All").tag(Optional<ComponentPurpose>.none)
                ForEach(ComponentPurpose.allCases, id: \.self) { purpose in
                    Text(verbatim: MacTransaction.name(purpose)).tag(Optional(purpose))
                }
            }.frame(maxWidth: 185)
            Picker("Account", selection: $query.account) {
                Text("All").tag(Optional<ScopedReference<AccountUnit>>.none)
                let names = MacJournalNames(read.ledger)
                ForEach(read.ledger.units, id: \.id) { unit in
                    Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code)
                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)))
                }
            }.frame(maxWidth: 230)
            if !hidden {
                Button("Category", systemImage: "arrow.up.arrow.down") {
                    let reverse = sort.first?.keyPath == \MacTransaction.category && sort.first?.order == .forward
                    sort = [KeyPathComparator(\MacTransaction.category, order: reverse ? .reverse : .forward)]
                }
                .labelStyle(.iconOnly).help("Sort by category")
            }
        }
    }

    private func totals(_ totals: NativeTransactionTotals) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 32) {
                ForEach(totals.lines, id: \.income.currency.code) { line in
                    VStack(alignment: .leading) {
                        Text("Difference").foregroundStyle(.secondary)
                        LumenMoneyText(money: line.difference, signed: true)
                    }
                    VStack(alignment: .leading) {
                        Text("Income").foregroundStyle(.secondary)
                        LumenMoneyText(money: line.income, size: .row)
                    }
                    VStack(alignment: .leading) {
                        Text("Expense").foregroundStyle(.secondary)
                        LumenMoneyText(money: line.expense, size: .row)
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func cell(_ row: MacTransaction) -> some View {
        HStack {
            NativeEntityMark(identity: row.mark, form: .disc)
            VStack(alignment: .leading) {
                Text(verbatim: row.title)
                if !hidden && !row.category.isEmpty {
                    Text(verbatim: row.category).foregroundStyle(.secondary)
                } else if row.kind != row.title {
                    Text(verbatim: row.kind).foregroundStyle(.secondary)
                }
            }.lineLimit(1)
        }.padding(.vertical, 4)
    }

    private func dayHeader(_ day: NativeTransactionDay) -> some View {
        HStack {
            MacFinancialDateText(day: day.date)
            Spacer()
            ForEach(day.totals.lines, id: \.income.currency.code) { line in
                LumenMoneyText(money: line.difference, size: .row, signed: true)
            }
        }
    }

    private var byDay: Bool { sort.first?.keyPath == \MacTransaction.date }

    private var recordHeaderWidth: CGFloat {
        32 + NSTableHeaderCell(textCell: String(localized: "Record")).attributedStringValue.size().width
    }

    @ViewBuilder private var orderButton: some View {
        if byDay {
            let newest = sort.first?.order == .reverse
            Button(
                newest ? LocalizedStringKey("Newest first") : "Oldest first",
                systemImage: newest ? "arrow.down" : "arrow.up"
            ) {
                sort = [KeyPathComparator(\MacTransaction.date, order: newest ? .forward : .reverse)]
            }
            .font(.footnote)
            .controlSize(.small)
            .frame(height: 28)
            .padding(.leading, recordHeaderWidth)
        }
    }

    private func table(_ shown: [NativeTransactionDay]) -> some View {
        let names = MacJournalNames(read.ledger)
        let days = sort.first?.order == .forward ? Array(shown.reversed()) : shown
        let rows = days.map { day in day.records.map { MacTransaction($0, book: read.ledger, names: names) } }
        return Table(of: MacTransaction.self, selection: $selection, sortOrder: $sort, columnCustomization: $columns) {
            TableColumn("Record", value: \.title) { row in
                cell(row)
            }.width(min: 160, ideal: 240).customizationID("record")
            TableColumn("Account", value: \.account).width(min: 72, ideal: 125).customizationID("account")
            if !byDay {
                TableColumn("Date", value: \.date) { row in MacFinancialDateText(day: row.date) }
                    .width(min: 88, ideal: 115).customizationID("date")
            }
            if hidden {
                TableColumn("Amount") { row in MacTransactionAmounts(row: row) }.alignment(.trailing).customizationID(
                    "amount")
            }
            if !hidden {
                TableColumn("Amount", value: \.order) { row in MacTransactionAmounts(row: row) }.alignment(.trailing)
                    .customizationID("amount")
            }
        } rows: {
            if byDay {
                ForEach(days.indices, id: \.self) { index in
                    Section {
                        ForEach(rows[index]) { TableRow($0) }
                    } header: {
                        dayHeader(days[index])
                    }
                }
            } else {
                ForEach(rows.flatMap { $0 }.sorted(using: sort)) { TableRow($0) }
            }
        }
        .scrollContentBackground(.hidden)
        .alternatingRowBackgrounds(.disabled)
        .overlay(alignment: .topLeading) { orderButton }
        .onChange(of: sort) { old, _ in
            if byDay, old.first?.keyPath != \MacTransaction.date {
                sort = [KeyPathComparator(\MacTransaction.date, order: .reverse)]
            }
        }
        .macVeil(padding: 8)
        .modifier(MacTableCommands(read: read, selection: $selection, editable: editable, edit: edit))
    }
}

private struct MacTableCommands: ViewModifier {
    let read: FinancialEngineRead
    @Binding var selection: Set<EntityID<LedgerEvent>>
    let editable: Bool
    let edit: (LedgerEvent) -> Void

    func body(content: Content) -> some View {
        content
            .contextMenu(forSelectionType: EntityID<LedgerEvent>.self) { ids in
                if ids.count == 1, let id = ids.first, let event = read.ledger.event(id: id) {
                    Button("Edit") {
                        selection = ids; edit(event)
                    }.disabled(!editable || !event.isEditableInEntryForm)
                }
            } primaryAction: { ids in
                if editable, ids.count == 1, let id = ids.first, let event = read.ledger.event(id: id),
                    event.isEditableInEntryForm
                {
                    edit(event)
                }
            }
    }
}
