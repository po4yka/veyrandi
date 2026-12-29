import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacTradeForm: View {
    let review: MacCapitalReview
    let asset: InvestmentAsset
    let source: InvestmentHoldingPlan
    let side: TradeSide
    @Environment(\.locale) private var locale
    @State private var account: ScopedReference<AccountUnit>?
    @State private var date = Date()
    @State private var quantity = ""
    @State private var gross = ""
    @State private var fee = ""
    @State private var lots: [EntityID<CostLot>: String] = [:]
    @State private var projection: InvestmentTradeProjection?
    private var read: FinancialEngineRead { review.edit.source }
    private var currency: Currency { source.costCurrency }
    private var inventory: [CostInventoryLot] {
        guard side == .sell, source.position.basis.costPolicy == .selectedLots,
            let day = MacFinancialDateText.localDay(date)
        else { return [] }
        return NativeInvestmentCalculation.value(source, read: read, cutoff: day, at: Date())?.cost.value?.inventory
            .lots ?? []
    }

    var body: some View {
        MacCapitalForm(
            review: review, complete: account != nil, prepare: { review.prepare(checking: issue, prepare) },
            fields: { fields })
    }

    @ViewBuilder private var fields: some View {
        Section {
            Text(verbatim: asset.asset.definition.name)
            accounts
            DatePicker("Date", selection: $date, displayedComponents: .date).onChange(of: date) { lots = [:] }
            TextField("Quantity", text: $quantity)
            TextField("Gross amount", text: $gross)
            TextField("Fee", text: $fee)
            LabeledContent("Currency", value: currency.code)
        } header: {
            Text(side == .buy ? LocalizedStringKey("Buy") : "Sell")
        }.disabled(review.ready)
        if side == .sell && source.position.basis.costPolicy == .selectedLots {
            Section("Selected lots") {
                ForEach(inventory, id: \.lot.id) { lot in
                    LabeledContent {
                        Text(verbatim: lot.quantity.macQuantity(locale))
                    } label: {
                        MacFinancialDateText(day: lot.acquired)
                    }
                    TextField(
                        "Selected lot quantity",
                        text: Binding(get: { lots[lot.lot.id] ?? "" }, set: { lots[lot.lot.id] = $0 }))
                }
                Text("Selected lot quantities must match the trade quantity.")
            }.disabled(review.ready)
        }
        if review.ready, let projection {
            MacTradeImpact(
                book: read.ledger, before: projection.before, after: projection.after,
                prior: projection.beforeBalances, balances: projection.balances)
        }
    }

    private var accounts: some View {
        let book = read.ledger
        let names = MacJournalNames(book)
        let active = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        let units = book.units.filter {
            $0.metadata.state.isActive && active.contains($0.account.id) && $0.currency == currency
        }
        return Picker("Account", selection: $account) {
            Text("Choose").tag(ScopedReference<AccountUnit>?.none)
            ForEach(units, id: \.id) { unit in
                Text(verbatim: names.accounts[unit.id] ?? unit.currency.code)
                    .tag(Optional(ScopedReference(spaceID: book.spaceID, id: unit.id)))
            }
        }
    }

    private var issue: Text? {
        let places = asset.asset.definition.quantityPrecision
        return MacCapitalIssue.future(date, cutoff: review.edit.today)
            ?? MacCapitalIssue.number(quantity, in: Text("Quantity"), places: places, locale: locale)
            ?? MacFormIssue.amount(gross, in: Text("Gross amount"), currency: currency, locale: locale)
            ?? (fee.isEmpty
                ? nil : MacFormIssue.amount(fee, in: Text("Fee"), currency: currency, locale: locale, allowsZero: true))
            ?? inventory.lazy.compactMap { lot in
                lots[lot.lot.id].flatMap { text in
                    text.isEmpty
                        ? nil
                        : MacCapitalIssue.number(
                            text, in: Text("Selected lot quantity"), places: places, locale: locale)
                }
            }.first
    }

    private func prepare(_ device: UUID, _ now: Date) throws -> LedgerCommand {
        guard let day = MacFinancialDateText.localDay(date) else { throw DomainValidationError.invalidValue("date") }
        var input = NativeInvestmentTradeInput(
            source: source, side: side, cutoff: review.edit.today,
            timeZoneIdentifier: TimeZone.current.identifier)
        input.date = day
        input.unit = account
        for lot in inventory {
            guard let text = lots[lot.lot.id], !text.isEmpty else { continue }
            let value = try parse(text)
            if !value.isZero { input.selectedLots.append(try SpecificLotQuantity(lot: lot.lot, quantity: value)) }
        }
        let amounts = try NativeInvestmentTradeAmounts(
            quantity: parse(quantity),
            gross: LocalizedMoneyInput.parse(gross, currency: currency, locale: locale),
            fees: LocalizedMoneyInput.parse(fee.isEmpty ? "0" : fee, currency: currency, locale: locale))
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input, amounts: amounts, read: read, deviceID: device, at: now)
        projection = prepared.projection
        return prepared.command
    }

    private func parse(_ text: String) throws -> ExactDecimal {
        try NativeLocalizedDecimalInput.parse(
            text, maximumFractionDigits: asset.asset.definition.quantityPrecision, localeIdentifier: locale.identifier)
    }
}

struct MacReverseTrade: View {
    let review: MacCapitalReview
    let asset: InvestmentAsset
    let source: InvestmentHoldingPlan
    let trade: Trade
    @State private var reason = ""
    @State private var projection: InvestmentReversalProjection?

    var body: some View {
        MacCapitalForm(
            review: review, complete: !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, prepare: prepare
        ) { fields }
    }

    @ViewBuilder private var fields: some View {
        Section("Reverse trade") {
            Text(verbatim: asset.asset.definition.name)
            MacTradeSummary(trade: trade)
            TextField("Reason", text: $reason, axis: .vertical).disabled(review.ready)
        }
        if review.ready, let projection {
            MacTradeImpact(
                book: review.edit.source.ledger, before: projection.before, after: projection.after,
                prior: projection.beforeBalances, balances: projection.balances)
        }
    }

    private func prepare() {
        review.prepare { device, now in
            let prepared = try NativeInvestmentReversalPreparation.prepare(
                position: source.position.id, trade: trade.id,
                reason: reason, read: review.edit.source, deviceID: device, operationID: UUID(), at: now,
                cutoff: review.edit.today,
                timeZoneIdentifier: TimeZone.current.identifier)
            projection = prepared.projection
            return prepared.command
        }
    }
}

private struct MacTradeImpact: View {
    let book: LedgerBook
    let before: InvestmentEvaluation
    let after: InvestmentEvaluation
    let prior: [LedgerUnitBalance]
    let balances: [LedgerUnitBalance]
    @Environment(\.locale) private var locale

    var body: some View {
        Section("Before") { facts(before, prior) }
        Section("After") { facts(after, balances) }
    }

    @ViewBuilder private func facts(_ evaluation: InvestmentEvaluation, _ values: [LedgerUnitBalance]) -> some View {
        let names = MacJournalNames(book)
        LabeledContent("Quantity", value: evaluation.holding.value?.quantity.macQuantity(locale) ?? "—")
        ForEach(values, id: \.unit.id) { value in
            LabeledContent {
                if case .anchored(let amount) = value.basis {
                    LumenMoneyText(money: amount, size: .row)
                } else {
                    Text("Unavailable")
                }
            } label: {
                Text(verbatim: names.accounts[value.unit.id] ?? "—")
            }
        }
    }
}
