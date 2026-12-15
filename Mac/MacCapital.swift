import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCapital: View {
    let report: MacReport
    let ledger: MacLedger
    let read: FinancialEngineRead
    @Bindable var selection: MacCapitalSelection
    @Binding var selectedUnit: EntityID<AccountUnit>?
    let create: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var sort = [KeyPathComparator(\MacReport.Balance.name)]
    @State private var restoreFailed = false
    @State private var growth = false
    private var archived: [Account] {
        ledger.read?.ledger.accounts.filter { $0.metadata.state == .archived } ?? []
    }
    private var capital: NativeOverviewCapital { report.snapshot.capital }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                MacCapitalTrend(capital: capital)
                VStack(alignment: .leading, spacing: 12) {
                    LabeledContent("Assets") {
                        LumenMoneyText(money: capital.assetTotal, size: .row, estimated: capital.estimates.assets)
                    }
                    LabeledContent("Liabilities") {
                        LumenMoneyText(
                            money: capital.liabilityTotal, size: .row, estimated: capital.estimates.liabilities)
                    }
                    if !capital.gaps.isEmpty { Text("Some values are unavailable.").foregroundStyle(.secondary) }
                }.macVeil()
            }
            Picker("Capital", selection: $selection.kind) {
                ForEach(MacCapitalSelection.Kind.allCases, id: \.self) { kind in Text(kind.title).tag(kind) }
            }.labelsHidden().pickerStyle(.segmented)
            if selection.kind == .accounts {
                accountHeader
                Table(report.balances.sorted(using: sort), selection: $selectedUnit, sortOrder: $sort) {
                    TableColumn("Account", value: \.name)
                    TableColumn("Account type") { row in Text(MacEntryForm.label(row.account.type)) }
                    TableColumn("Currency", value: \.code).width(min: 60, ideal: 90)
                    TableColumn("Balance") { row in
                        LumenMoneyText(money: row.amount, currency: row.unit.currency, size: .row)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }.scrollContentBackground(.hidden)
            } else {
                MacCapitalPositions(read: read, capital: capital, selection: selection, canWrite: ledger.canSave)
            }
        }.padding().navigationTitle("Capital")
            .toolbar {
                Button("Growth scenario", systemImage: "chart.line.uptrend.xyaxis") { growth = true }
                    .disabled(hidden).accessibilityIdentifier("capitalGrowth")
            }
            .sheet(isPresented: $growth) {
                MacCapitalGrowth(read: read, request: report.request, initial: capital.netWorth)
                    .id(report.request).modifier(MacSheetPrivacy())
            }
    }

    @ViewBuilder private var accountHeader: some View {
        HStack {
            Text("Accounts").font(.body.weight(.medium))
            Spacer()
            if !archived.isEmpty {
                Menu("Restore account") {
                    ForEach(archived, id: \.id) { account in
                        Button {
                            restore(account)
                        } label: {
                            Text(verbatim: account.name)
                        }
                    }
                }.fixedSize().disabled(!ledger.canSave || hidden)
            }
            Button("New account", systemImage: "plus", action: create)
                .accessibilityIdentifier("addAccount")
                .disabled(!ledger.canSave || hidden)
        }
        if restoreFailed { Text("Could not save. Check the book and try again.") }
    }

    private func restore(_ account: Account) {
        guard let read = ledger.read, read.ledger.accounts.contains(account) else { restoreFailed = true; return }
        Task {
            restoreFailed =
                !(await ledger.apply(in: read) { device, instant in
                    try NativeAccountManagement.restore(
                        account.id, book: read.ledger, deviceID: device, operationID: UUID(), at: instant)
                })
        }
    }
}

struct MacCapitalTrend: View {
    let capital: NativeOverviewCapital
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @State private var selected: FinancialDate?
    @State private var hover: FinancialDate?

    var body: some View {
        let point = capital.monthly.first { $0.date == (hover ?? selected) }
        MacBlock("Net worth") {
            MacFinancialDateText(day: point?.date ?? capital.asOf).foregroundStyle(.secondary)
            LumenMoneyText(
                money: point == nil ? capital.netWorth : point?.netWorth,
                estimated: point?.estimates.netWorth ?? capital.estimates.netWorth
            )
            .accessibilityIdentifier("netWorth")
            if !hidden && capital.monthly.count > 1 {
                let peak = capital.monthly.compactMap { $0.netWorth?.amount.doubleApproximation }.map(abs).max() ?? 0
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(capital.monthly, id: \.date) { item in
                        Button {
                            selected = selected == item.date ? nil : item.date
                        } label: {
                            let raw = item.netWorth?.amount.doubleApproximation ?? 0
                            Capsule()
                                .fill(raw < 0 ? Lumen.overspend : Lumen.income)
                                .frame(maxWidth: 20).frame(height: peak > 0 ? 52 * abs(raw) / peak : 0)
                                .frame(maxWidth: .infinity, minHeight: 52, alignment: .bottom)
                                .opacity(item.date == point?.date ? 1 : 0.64).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            MacFinancialDateText.label(item.date, locale: locale, calendar: .current) ?? ""
                        )
                        .accessibilityValue(item.netWorth.map { LumenFigureParts.spoken($0, locale: locale) } ?? "")
                        .onHover { inside in hover = inside ? item.date : nil }
                    }
                }
            }
            if let change = point == nil ? capital.monthChange : point?.change {
                LabeledContent("Change") {
                    LumenMoneyText(
                        money: change, size: .row, signed: true,
                        estimated: point?.changeEstimated ?? capital.changeEstimated)
                }
            }
        }.onChange(of: hidden) {
            selected = nil; hover = nil
        }
    }
}

struct MacAccountDetail: View {
    let account: Account
    let unit: AccountUnit
    let ledger: MacLedger
    let selection: MacCapitalSelection
    let records: () -> Void
    let transfer: () -> Void
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var failed = false
    @State private var archiving = false
    @State private var currency = Currency.eur.code

    var body: some View {
        Form {
            Section {
                Text(verbatim: account.name).font(.body.weight(.medium))
                Text(MacEntryForm.label(account.type))
                LabeledContent("Currency", value: unit.currency.code)
                if let read = ledger.read,
                    let opening = read.ledger.openings.first(where: {
                        $0.accountUnit.id == unit.id && $0.metadata.state.isActive
                    })
                {
                    Button("Edit account") { selection.open(.account(account, opening), in: read) }
                        .disabled(hidden || !ledger.canSave)
                }
                Button("Transactions", action: records)
                Button("Transfer", action: transfer)
                    .disabled(hidden || !ledger.canSave || ledger.read?.ledger.units.count == 1)
            }
            if !hidden, let book = ledger.read?.ledger {
                MacAccountReconciliation(ledger: ledger, unit: unit)
                MacAccountHistory(
                    records: book.reconciliations.filter {
                        $0.accountUnit == .init(spaceID: book.spaceID, id: unit.id)
                    })
            }
            controls
            if failed { Text("Could not save. Check the book and try again.") }
        }.formStyle(.grouped).scrollContentBackground(.hidden)
    }

    private var controls: some View {
        Section {
            Toggle(
                "Include in totals",
                isOn: Binding(
                    get: { account.inclusion.inTotals },
                    set: { next in
                        update { book, device, now in
                            try NativeAccountManagement.setInTotals(
                                next, account: account.id, book: book, deviceID: device, operationID: UUID(),
                                at: now)
                        }
                    }))
            Picker("Currency", selection: $currency) {
                ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
            }
            Button("Add currency") {
                update { book, device, now in
                    guard let code = Currency(isoCode: currency), let day = MacFinancialDateText.localDay(now)
                    else { throw DomainValidationError.conflict }
                    return try NativeAccountManagement.addUnit(
                        code, to: account.id, opened: day, unitID: .init(), book: book,
                        deviceID: device, operationID: UUID(), at: now)
                }
            }.disabled(
                ledger.read?.ledger.units.contains { $0.account.id == account.id && $0.currency.code == currency }
                    == true)
            Button("Archive account") { archiving = true }
                .confirmationDialog("Archive account?", isPresented: $archiving) {
                    Button("Archive account") {
                        update { book, device, now in
                            try NativeAccountManagement.archive(
                                account.id, book: book, deviceID: device, operationID: UUID(), at: now)
                        }
                    }
                }
        }.disabled(!ledger.canSave || hidden)
    }

    private func update(_ make: @escaping (LedgerBook, UUID, Date) throws -> LedgerCommand) {
        guard let read = ledger.read, read.ledger.accounts.contains(account) else { failed = true; return }
        Task {
            failed = !(await ledger.apply(in: read) { try make(read.ledger, $0, $1) })
            if !failed
                && ledger.read?.ledger.accounts.first(where: { $0.id == account.id })?.metadata.state.isActive != true
            {
                close()
            }
        }
    }
}

private struct MacAccountReconciliation: View {
    let ledger: MacLedger
    let unit: AccountUnit
    @Environment(\.locale) private var locale
    @State private var date = Date()
    @State private var statement = ""
    @State private var review: Review?
    @State private var failed = false

    private struct Review {
        let source: FinancialEngineRead
        let statement: Money
        let result: NativeAccountManagement.Reconciliation
    }

    var body: some View {
        Section("Reconcile account") {
            DatePicker("Date", selection: $date, displayedComponents: .date)
                .disabled(review != nil)
            if let review {
                LabeledContent("Statement balance") { LumenMoneyText(money: review.statement, size: .row) }
                LabeledContent("Book balance") { LumenMoneyText(money: review.result.ledger, size: .row) }
                if review.result.difference.isZero {
                    Text("The book matches the statement.")
                } else {
                    LabeledContent("Adjustment") { LumenMoneyText(money: review.result.difference, size: .row) }
                }
                if review.source.basis != ledger.read?.basis { Text("The book changed. Check the preview again.") }
                Button("Change review") {
                    self.review = nil; failed = false
                }
                Button("Save reconciliation") { save(review) }
                    .disabled(!ledger.canSave || review.source.basis != ledger.read?.basis)
            } else {
                TextField("Statement balance", text: $statement)
                    .accessibilityIdentifier("statementBalance")
                Button("Review changes") { prepare() }
                    .disabled(statement.isEmpty || !ledger.canSave)
            }
            if failed {
                Text(
                    review == nil
                        ? LocalizedStringKey("Check the statement balance and date.")
                        : "Could not save. Check the book and try again.")
            }
        }
    }

    private func prepare() {
        guard let read = ledger.read, let session = ledger.session, let day = MacFinancialDateText.localDay(date),
            let amount = LocalizedMoneyInput.money(statement, currency: unit.currency, locale: locale)
        else { failed = true; return }
        do {
            let result = try NativeAccountManagement.reconcile(
                .init(spaceID: read.ledger.spaceID, id: unit.id), asOf: day, statement: amount,
                book: read.ledger, deviceID: session.deviceID, operationID: UUID(), at: Date())
            review = Review(source: read, statement: amount, result: result)
            failed = false
        } catch { failed = true }
    }

    private func save(_ check: Review) {
        Task {
            failed = !(await ledger.apply(in: check.source) { _, _ in check.result.command })
            if !failed { statement = ""; review = nil }
        }
    }
}
