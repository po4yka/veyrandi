import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacCapital: View {
    @Environment(\.locale) private var locale
    let report: MacReport
    let ledger: MacLedger
    let read: FinancialEngineRead
    @Bindable var selection: MacCapitalSelection
    @Binding var selectedUnit: EntityID<AccountUnit>?
    let create: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.macInspectorReserve) private var reserve
    @Environment(\.openSettings) private var openSettings
    @State private var sort = [KeyPathComparator(\MacReport.Balance.name)]
    @State private var compact = false
    @State private var restoreFailed = false
    private var archived: [Account] {
        ledger.read?.ledger.accounts.filter { $0.metadata.state == .archived } ?? []
    }
    private var capital: NativeOverviewCapital { report.snapshot.capital }

    private var summary: some View {
        let layout =
            compact
            ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return layout {
            MacCapitalTrend(capital: capital, display: ledger.display, chart: selection)
            VStack(alignment: .leading, spacing: 12) {
                LabeledContent("Assets") {
                    MacKnownAmount(
                        total: capital.assetTotal, estimated: capital.estimates.assets,
                        known: capital.partial?.assets, knownEstimated: capital.partial?.estimates.assets == true,
                        size: .row)
                }.accessibilityIdentifier("capitalAssets")
                LabeledContent("Liabilities") {
                    MacKnownAmount(
                        total: capital.liabilityTotal, estimated: capital.estimates.liabilities,
                        known: capital.partial?.liabilities,
                        knownEstimated: capital.partial?.estimates.liabilities == true, size: .row)
                }
                if !hidden {
                    ForEach((capital.assets + capital.liabilities).filter { $0.gap != nil }, id: \.id) { item in
                        repair(item)
                    }
                }
                Button("Growth scenario", systemImage: "chart.line.uptrend.xyaxis") { selection.insight = .growth }
                    .disabled(hidden).accessibilityIdentifier("capitalGrowth")
            }.macCard()
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            summary
            let kinds = Picker("Capital", selection: $selection.kind) {
                ForEach(MacCapitalSelection.Kind.allCases, id: \.self) { kind in Text(kind.title).tag(kind) }
            }.labelsHidden()
            ViewThatFits(in: .horizontal) {
                kinds.pickerStyle(.segmented).fixedSize().padding(.trailing, reserve)
                kinds.pickerStyle(.menu)
            }
            if selection.kind == .accounts {
                accountHeader
                Table(report.balances.sorted(using: sort), selection: $selectedUnit, sortOrder: $sort) {
                    TableColumn("Account", value: \.name)
                    if !compact {
                        TableColumn("Account type") { row in Text(MacEntryForm.label(row.account.type)) }
                        TableColumn("Currency", value: \.code).width(min: 60, ideal: 90)
                    }
                    TableColumn("Balance") { row in
                        LumenMoneyText(money: row.amount, currency: row.unit.currency, size: .row)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .scrollContentBackground(.hidden)
                .alternatingRowBackgrounds(.disabled)
                .macCard(padding: 8)
            } else {
                MacCapitalPositions(read: read, capital: capital, selection: selection, canWrite: ledger.canSave)
            }
        }.onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            compact = $0 - reserve < 560
        }
        .padding().navigationTitle(String(localized: LocalizedStringResource("Capital", locale: locale)))
    }

    @ViewBuilder private func repair(_ item: NativeOverviewPosition) -> some View {
        let owners = read.ledger.capital
        HStack {
            Text(verbatim: item.name)
            Spacer()
            switch item.gap {
            case .price:
                if let holding = owners.holdings.first(where: { $0.position.id == item.holdingID }),
                    let asset = owners.assets.first(where: { $0.asset.id == holding.position.asset.id })
                {
                    Button("Add price") { selection.open(.price(asset, nil), in: read) }
                        .disabled(!ledger.canSave).accessibilityIdentifier("capitalAddPrice")
                } else {
                    MacPositionGap(item: item).foregroundStyle(.secondary)
                }
            case .rate:
                Button("Add a rate") {
                    ledger.settingsRequest = MacSettingsRequest(tab: .currencies, rate: rateCurrency(item))
                    openSettings()
                }.accessibilityIdentifier("capitalAddRate")
            case .notOpened, nil:
                MacPositionGap(item: item).foregroundStyle(.secondary)
            }
        }
    }

    private func rateCurrency(_ item: NativeOverviewPosition) -> Currency? {
        let book = read.ledger
        if let unit = item.accountUnitID, let found = book.units.first(where: { $0.id == unit }) {
            return found.currency
        }
        if let holding = book.capital.holdings.first(where: { $0.position.id == item.holdingID }),
            let asset = book.capital.assets.first(where: { $0.asset.id == holding.position.asset.id })
        {
            let quote = asset.quotes.first { $0.id == asset.selectedQuote?.id } ?? asset.quotes.last
            return quote?.basis.unitPrice.currency
        }
        let rates = Set(capital.missing.compactMap { if case .rate(let currency) = $0 { currency } else { nil } })
        return rates.count == 1 ? rates.first : nil
    }

    @ViewBuilder private var accountHeader: some View {
        HStack {
            Text("Accounts").font(Font.allo(.body, weight: .medium))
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
        MacInspectorContent {
            Section {
                Text(verbatim: account.name).font(Font.allo(.body, weight: .medium))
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
        }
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
        VStack(alignment: .leading, spacing: 12) {
            Text("Reconcile account").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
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
                Button("Edit details") {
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

struct MacKnownAmount: View {
    let total: Money?
    let estimated: Bool
    let known: Money?
    let knownEstimated: Bool
    var size = LumenMoneyText.Size.card
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        if total == nil, let known {
            VStack(alignment: size == .row ? .trailing : .leading, spacing: 4) {
                LumenMoneyText(money: known, size: size, estimated: knownEstimated)
                if !hidden {
                    Text("Known amounts only").font(Font.allo(.subheadline)).foregroundStyle(.secondary)
                        .accessibilityIdentifier("capitalPartial")
                }
            }
        } else {
            LumenMoneyText(money: total, size: size, estimated: estimated)
        }
    }
}
