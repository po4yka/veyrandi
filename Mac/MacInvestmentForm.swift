import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacInvestmentForm: View {
    let review: MacCapitalReview
    @Environment(\.locale) private var locale
    @State private var name = ""
    @State private var symbol = ""
    @State private var unitName = ""
    @State private var kind = AssetKind.share
    @State private var precision = 2
    @State private var freshness = ""
    @State private var date = Date()
    @State private var currency: Currency?
    @State private var account: ScopedReference<Account>?
    @State private var quantity = ""
    @State private var ownership = "100"
    @State private var cost = ""
    @State private var included = true
    @State private var loaded = false
    private var read: FinancialEngineRead { review.edit.source }

    var body: some View {
        Group {
            switch review.edit.action {
            case .investment:
                Section("New investment") {
                    Picker("Type", selection: $kind) {
                        ForEach([AssetKind.share, .fund, .bond, .crypto, .property, .vehicle, .other], id: \.self) {
                            Text(Self.title($0)).tag($0)
                        }
                    }
                    identity
                }
                opening
                Text("Saving a holding does not change account cash.")
            case .metadata(let asset):
                Section("Edit investment") {
                    Text(verbatim: asset.asset.definition.name)
                    identity
                    TextField("Freshness, days", text: $freshness)
                    Text("Changes apply to all holdings of this asset.")
                }
            case .price(let asset, let original):
                Section("Unit price") {
                    Text(verbatim: asset.asset.definition.name)
                    if let original {
                        LabeledContent("Previous value") { LumenMoneyText(money: original.basis.unitPrice, size: .row) }
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    MacCapitalCurrency(currency: $currency)
                    TextField("Unit price", text: $cost)
                    Text("This price will be used for valuation.")
                }
            default: EmptyView()
            }
        }.disabled(review.ready).onAppear { if !loaded { load() } }
        if !review.ready {
            Button("Review changes") { review.prepare(checking: issue, prepare) }
                .disabled(review.stale || !review.ledger.canSave)
        }
    }

    @ViewBuilder private var identity: some View {
        TextField("Name", text: $name).accessibilityIdentifier("investmentName")
        TextField("Symbol (optional)", text: $symbol)
        TextField("Unit name", text: $unitName)
        Stepper(value: $precision, in: 0...38) {
            LabeledContent("Decimal places", value: String(precision))
        }
    }

    private var opening: some View {
        Section("Opening position") {
            DatePicker("Opening date", selection: $date, displayedComponents: .date)
            Picker("Account", selection: $account) {
                Text("None").tag(ScopedReference<Account>?.none)
                ForEach(read.ledger.accounts.filter { $0.metadata.state.isActive }, id: \.id) { owner in
                    Text(verbatim: owner.name).tag(Optional(ScopedReference(spaceID: read.basis.spaceID, id: owner.id)))
                }
            }
            MacCapitalCurrency(currency: $currency)
            TextField("Position quantity", text: $quantity)
            TextField("Ownership percent", text: $ownership)
            TextField("Cost basis (optional)", text: $cost)
            Toggle("Include in net worth", isOn: $included)
        }
    }

    private func load() {
        loaded = true
        currency = review.ledger.currencies?.reportingCurrency ?? read.ledger.units.first?.currency
        switch review.edit.action {
        case .metadata(let asset):
            let data = NativeInvestmentMetadataInput(source: asset)
            name = data.name
            symbol = data.symbol
            unitName = data.unitName
            precision = data.quantityPrecision
            freshness = String(data.manualFreshnessDays)
        case .price(let asset, let quote):
            let prior = quote?.basis.unitPrice
            currency = prior?.currency ?? asset.quotes.last?.basis.unitPrice.currency ?? currency
            date = quote?.basis.financialDate.macDate ?? date
            cost = prior?.amount.macQuantity(locale) ?? ""
        default: break
        }
    }

    private var issue: Text? {
        let today = review.edit.today
        switch review.edit.action {
        case .investment:
            return MacFormIssue.name(name) ?? MacCapitalIssue.currency(currency)
                ?? MacCapitalIssue.future(date, cutoff: today)
                ?? MacCapitalIssue.number(quantity, in: Text("Position quantity"), places: precision, locale: locale)
                ?? MacCapitalIssue.percent(ownership, in: Text("Ownership percent"), locale: locale)
                ?? MacCapitalIssue.number(cost, in: Text("Cost basis (optional)"), locale: locale, optional: true)
        case .metadata:
            return MacFormIssue.name(name) ?? MacCapitalIssue.days(freshness, in: Text("Freshness, days"))
        case .price:
            return MacCapitalIssue.currency(currency) ?? MacCapitalIssue.future(date, cutoff: today)
                ?? MacCapitalIssue.number(cost, in: Text("Unit price"), locale: locale)
        default: return nil
        }
    }

    private func prepare(_ device: UUID, _ now: Date) throws -> LedgerCommand {
        guard let day = MacFinancialDateText.localDay(date) else { throw DomainValidationError.invalidValue("date") }
        switch review.edit.action {
        case .investment:
            var input = NativeInvestmentInput(spaceID: read.basis.spaceID, cutoff: review.edit.today)
            input.name = name
            input.symbol = symbol
            input.unitName = unitName
            input.quantityPrecision = precision
            input.kind = kind
            input.currency = currency
            input.account = account
            input.date = day
            input.included = included
            let opening = try NativeInvestmentOpening(
                quantity: NativeLocalizedDecimalInput.parse(
                    quantity, maximumFractionDigits: precision, localeIdentifier: locale.identifier),
                ownershipPercent: NativeLocalizedDecimalInput.parse(
                    ownership, maximumFractionDigits: 126, localeIdentifier: locale.identifier),
                cost: cost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : money())
            return try NativeInvestmentPreparation.prepare(
                input, opening: opening, read: read, deviceID: device, at: now
            ).command
        case .metadata(let asset):
            guard let days = Int(freshness.trimmingCharacters(in: .whitespacesAndNewlines)) else {
                throw DomainValidationError.invalidValue("freshness")
            }
            var input = NativeInvestmentMetadataInput(source: asset)
            input.name = name
            input.symbol = symbol
            input.unitName = unitName
            input.quantityPrecision = precision
            input.manualFreshnessDays = days
            return try NativeInvestmentMetadataPreparation.prepare(input, read: read, deviceID: device, at: now).command
        case .price(let asset, let quote):
            var input = try NativeInvestmentPriceInput(source: asset, cutoff: review.edit.today, editing: quote)
            input.date = day
            input.currency = currency
            return try NativeInvestmentPricePreparation.prepare(
                input, price: money(), read: read, deviceID: device, at: now
            ).command
        default: throw DomainValidationError.invalidValue("investment")
        }
    }

    private func money() throws -> Money {
        guard let currency else { throw DomainValidationError.invalidValue("currency") }
        return Money(
            try NativeLocalizedDecimalInput.parse(
                cost, maximumFractionDigits: 128, localeIdentifier: locale.identifier), currency: currency)
    }

    static func title(_ kind: AssetKind) -> LocalizedStringKey {
        switch kind {
        case .share: "Share"
        case .fund: "Fund"
        case .bond: "Bond"
        case .crypto: "Cryptocurrency"
        case .property: "Property"
        case .vehicle: "Vehicle"
        case .other: "Other"
        }
    }
}

extension ExactDecimal {
    func macQuantity(_ locale: Locale) -> String {
        decimalValue.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...128)))
    }
}
