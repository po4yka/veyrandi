import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacTransactions: View {
    let read: FinancialEngineRead
    let scopeLabel: MacRecordScope
    @Binding var query: NativeTransactionQuery
    @Binding var selection: Set<EntityID<LedgerEvent>>
    let edit: (LedgerEvent) -> Void
    let editable: Bool
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @State private var sort = [KeyPathComparator(\MacTransaction.date, order: .reverse)]
    @State private var results: NativeTransactionResults?
    @SceneStorage("transactionColumns") private var columns: TableColumnCustomization<MacTransaction>
    @Binding var monthKey: Int
    @Binding var visible: MacRecordHistory.IDs
    let searching: Bool
    @State private var compact = false
    @Environment(\.macInspectorReserve) private var reserve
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
                    visible = []
                    guard let day = request.date else { failed = true; results = nil; return }
                    let found = await request.query.search(
                        book: read.ledger, locale: request.locale,
                        hidden: request.hidden, today: day, lifeTime: nil)
                    guard !Task.isCancelled else { return }
                    results = found
                    failed = found == nil
                    if let day = query.day, found?.days.contains(where: { $0.date == day }) != true { query.day = nil }
                    updateSelection(found)
                }
        }
        .onChange(of: hidden) {
            if hidden {
                sort = [KeyPathComparator(\MacTransaction.date, order: .reverse)]
                query.remove(.amount)
                query.remove(.category)
                if query.isAmountLookup { query.text = "" }
            }
        }
        .onChange(of: query.day) { _, _ in
            updateSelection(results)
        }
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            compact = $0 - reserve < 530
        }
        .navigationTitle(String(localized: LocalizedStringResource("Transactions", locale: locale)))
    }

    private func updateSelection(_ result: NativeTransactionResults?) {
        visible = Set(visibleDays(result).flatMap { $0.records.map(\.id) })
        selection.formIntersection(visible)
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
            if hidden && (searching || !query.text.isEmpty) {
                Text("Amount search is off while amounts are hidden.").foregroundStyle(.secondary)
            }
            if let results, !results.days.isEmpty {
                let days = visibleDays(results)
                HStack {
                    totals(query.day == nil ? results.totals : days.first?.totals ?? results.totals)
                    let count = days.reduce(0) { $0 + $1.records.count }
                    if compact {
                        Label(count.formatted(.number.locale(locale)), systemImage: "list.bullet")
                            .foregroundStyle(.secondary).accessibilityLabel("Records").accessibilityValue(
                                Text(count, format: .number))
                    } else {
                        LabeledContent("Records", value: count.formatted(.number.locale(locale))).fixedSize()
                    }
                }
                if !hidden, query.start == nil, let month,
                    monthKey != 0 || results.days.allSatisfy({ NativeStoryMonth(containing: $0.date) == month })
                {
                    MacDayLine(month: month, results: results, selection: $query.day)
                }
                table(days)
            } else if failed {
                ContentUnavailableView("Transactions unavailable", systemImage: "exclamationmark.triangle")
            } else if results != nil {
                noResults
            } else {
                ProgressView("Loading transactions")
            }
        }
    }
}

extension MacTransactions {
    private var noResults: some View {
        ContentUnavailableView {
            if filtered {
                Label("No matching records", systemImage: "magnifyingglass")
            } else if monthKey != 0 {
                Label("No records this month", systemImage: "calendar")
            } else {
                Label("No transactions", systemImage: "list.bullet")
            }
        } actions: {
            if monthKey != 0 || filtered {
                Button("Clear filters", action: showAll)
            }
        }
    }

    private func showAll() { query = .init(); monthKey = 0 }

    private var filtered: Bool {
        query.eventIDs != nil || !query.text.isEmpty || !query.appliedFilters(amountsHidden: hidden).isEmpty
    }

    private func dateControls(_ month: NativeStoryMonth) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                period(month)
                Spacer()
                filters(labeled: true).fixedSize()
            }
            VStack(alignment: .leading) {
                period(month)
                ViewThatFits(in: .horizontal) {
                    filters(labeled: true).fixedSize()
                    filters(labeled: false).labelsHidden()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private func period(_ month: NativeStoryMonth) -> some View {
        if query.eventIDs != nil {
            MacRecordScopeLabel(scope: scopeLabel, clearable: results?.days.isEmpty == false, clear: showAll)
        } else if let start = query.start, let end = query.end {
            HStack {
                MacFinancialDateText(day: start)
                Text(verbatim: "–")
                MacFinancialDateText(day: end)
            }.accessibilityElement(children: .combine)
        } else {
            monthScope(month)
        }
    }

    private func monthScope(_ month: NativeStoryMonth) -> some View {
        HStack {
            Toggle(
                "All dates",
                isOn: Binding(
                    get: { monthKey == 0 },
                    set: { all in
                        monthKey = all ? 0 : month.year * 100 + month.month
                        query.day = nil
                    })
            )
            .accessibilityIdentifier("allDates")
            MacMonthPicker(month: month, key: $monthKey, day: $query.day)
                .disabled(monthKey == 0)
                .opacity(monthKey == 0 ? 0 : 1)
                .accessibilityHidden(monthKey == 0)
        }.fixedSize()
    }

    private func filters(labeled: Bool) -> some View {
        HStack {
            Picker("Record type", selection: $query.purpose) {
                Text(labeled ? LocalizedStringKey("All") : "All types").tag(Optional<ComponentPurpose>.none)
                ForEach(ComponentPurpose.allCases, id: \.self) { purpose in
                    Text(verbatim: MacTransaction.name(purpose, locale: locale)).tag(Optional(purpose))
                }
            }.frame(maxWidth: 185)
            Picker("Account", selection: $query.account) {
                Text(labeled ? LocalizedStringKey("All") : "All accounts").tag(
                    Optional<ScopedReference<AccountUnit>>.none)
                let names = MacJournalNames(read.ledger)
                ForEach(read.ledger.units, id: \.id) { unit in
                    Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code)
                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)))
                }
            }.frame(maxWidth: 230)
            if !hidden {
                MacCategoryFilter(book: read.ledger, category: $query.category, labeled: labeled)
                MacCategorySort(sort: $sort, labeled: labeled)
            }
        }
    }

    private func totals(_ totals: NativeTransactionTotals) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: compact ? 12 : 32) {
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
                        Text("Spent").foregroundStyle(.secondary)
                        LumenMoneyText(money: line.expense, size: .row)
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

}

extension MacTransactions {
    private func cell(_ row: MacTransaction) -> some View {
        HStack {
            NativeEntityMark(identity: row.mark).frame(height: 30)
            VStack(alignment: .leading) {
                Text(verbatim: row.title)
                if compact { Text(verbatim: row.account).foregroundStyle(.secondary) }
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
        32
            + NSTableHeaderCell(textCell: String(localized: LocalizedStringResource("Record", locale: locale)))
            .attributedStringValue.size().width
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
            .font(Font.allo(.footnote))
            .controlSize(.small)
            .frame(height: 28)
            .padding(.leading, recordHeaderWidth)
        }
    }

    private func table(_ shown: [NativeTransactionDay]) -> some View {
        let names = MacJournalNames(read.ledger)
        let days = sort.first?.order == .forward ? Array(shown.reversed()) : shown
        let rows = days.map { day in
            day.records.map { MacTransaction($0, book: read.ledger, names: names, locale: locale) }
        }
        return Table(of: MacTransaction.self, selection: $selection, sortOrder: $sort, columnCustomization: $columns) {
            TableColumn("Record", value: \.title) { row in
                cell(row)
            }.width(min: compact ? 110 : 160, ideal: compact ? 132 : 240).customizationID("record")
            if !compact {
                TableColumn("Account", value: \.account).width(min: 72, ideal: 125).customizationID("account")
            }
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
        .background(MacTableFit(columns: [compact, byDay, hidden]))
        .scrollContentBackground(.hidden)
        .alternatingRowBackgrounds(.disabled)
        .overlay(alignment: .topLeading) { orderButton }
        .onChange(of: sort) { old, _ in
            if byDay, old.first?.keyPath != \MacTransaction.date {
                sort = [KeyPathComparator(\MacTransaction.date, order: .reverse)]
            }
        }
        .macCard(padding: 8)
        .modifier(MacTableCommands(read: read, selection: $selection, editable: editable, edit: edit))
    }
}
