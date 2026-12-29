import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacNoncashForm: View {
    let review: MacCapitalReview
    let source: NoncashPosition?
    let correction: NoncashValuation?
    @Environment(\.locale) private var locale
    @State private var draft: NativeNoncashInput?
    @State private var ownership = ""
    @State private var freshness = ""
    @State private var dated = Date()
    @State private var appraise = false
    @State private var currency: Currency?
    @State private var amount = ""
    private var book: LedgerBook { review.edit.source.ledger }

    var body: some View {
        Group {
            if let input = Binding($draft) {
                Group {
                    Section {
                        TextField("Name", text: input.name)
                        TextField("Ownership percent", text: $ownership)
                        TextField("Freshness, days", text: $freshness)
                        Toggle("Include in net worth", isOn: input.included)
                        Picker("Same as", selection: input.economicIdentity) {
                            Text("None").tag(String?.none)
                            ForEach(choices, id: \.id) { item in Text(verbatim: item.name).tag(Optional(item.id)) }
                        }
                        TextField("Note", text: input.note, axis: .vertical)
                    } header: {
                        Text("Asset")
                    }
                    Section {
                        if let correction {
                            LabeledContent("Previous value") { LumenMoneyText(money: correction.value, size: .row) }
                        } else {
                            Toggle("Add valuation", isOn: $appraise)
                        }
                        if appraise {
                            DatePicker("Date", selection: $dated, displayedComponents: .date).disabled(
                                correction != nil)
                            MacCapitalCurrency(currency: $currency)
                            TextField("Valuation", text: $amount)
                            TextField("Source", text: input.valuationSource)
                        }
                    }
                }.disabled(review.ready)
                if !review.ready {
                    Button("Review changes") { prepare(input.wrappedValue) }
                        .disabled(review.stale || !review.ledger.canSave)
                }
            } else if !review.invalid {
                ProgressView().onAppear { load() }
            }
        }
    }

    private var choices: [(id: String, name: String)] {
        let names = MacJournalNames(book)
        let units = book.units.map { ("unit:\($0.id.rawValue)", names.accounts[$0.id] ?? $0.currency.code) }
        let debts = book.capital.debts.map { ("debt:\($0.debt.id.rawValue)", $0.debt.definition.name) }
        let investments = book.capital.holdings.compactMap { plan -> (String, String)? in
            guard let asset = book.capital.assets.first(where: { $0.asset.id == plan.position.asset.id }) else {
                return nil
            }
            return ("holding:\(plan.position.id.rawValue)", asset.asset.definition.name)
        }
        return units + debts + investments
    }

    private func load() {
        var input = NativeNoncashInput(
            spaceID: book.spaceID, cutoff: review.edit.today, source: source)
        input.corrects = correction
        draft = input
        appraise = correction != nil || source == nil
        dated = input.date.macDate ?? dated
        currency =
            (correction ?? source?.valuations.last)?.value.currency ?? review.ledger.currencies?.reportingCurrency
        ownership = (input.ownership.decimalValue * 100).formatted(
            .number.locale(locale).precision(.fractionLength(0...4)))
        freshness = String(input.freshnessDays)
    }

    private func issue(_ entered: NativeNoncashInput) -> Text? {
        let valuation: Text? =
            appraise
            ? MacCapitalIssue.currency(currency) ?? MacCapitalIssue.future(dated, cutoff: review.edit.today)
                ?? currency.flatMap { found in
                    MacFormIssue.amount(
                        amount, in: Text("Valuation"), currency: found, locale: locale, allowsZero: true)
                }
            : nil
        return MacFormIssue.name(entered.name)
            ?? MacCapitalIssue.percent(ownership, in: Text("Ownership percent"), places: 4, locale: locale)
            ?? MacCapitalIssue.days(freshness, in: Text("Freshness, days")) ?? valuation
    }

    private func prepare(_ entered: NativeNoncashInput) {
        review.prepare(checking: issue(entered)) { device, now in
            let percent = try NativeLocalizedDecimalInput.parse(
                ownership, maximumFractionDigits: 4, localeIdentifier: locale.identifier)
            guard let fraction = NativePercentFraction.value(percent: percent), fraction.isPositive, fraction <= .one,
                let days = Int(freshness.trimmingCharacters(in: .whitespacesAndNewlines)),
                let day = MacFinancialDateText.localDay(dated)
            else { throw DomainValidationError.invalidValue("valuation") }
            var input = entered
            input.ownership = fraction
            input.freshnessDays = days
            input.date = day
            var value: Money?
            if appraise {
                guard let currency else { throw DomainValidationError.invalidValue("currency") }
                value = try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
            }
            return try NativeNoncashPreparation.prepare(
                input, value: value, read: review.edit.source, deviceID: device, at: now
            ).command
        }
    }
}

struct MacNoncashArchive: View {
    let review: MacCapitalReview
    let item: NoncashPosition
    @State private var date = Date()

    var body: some View {
        Section("Archive") {
            Text(verbatim: item.definition.name)
            DatePicker("Archive date", selection: $date, displayedComponents: .date).disabled(review.ready)
            if !review.ready {
                Button("Review changes") {
                    review.prepare { device, now in
                        guard let day = MacFinancialDateText.localDay(date) else {
                            throw DomainValidationError.invalidValue("date")
                        }
                        return try NativeNoncashArchivePreparation.prepare(
                            position: item.id, on: day, cutoff: review.edit.today,
                            read: review.edit.source, deviceID: device, operationID: UUID(), at: now
                        ).command
                    }
                }.disabled(review.stale || !review.ledger.canSave)
            }
        }
    }
}
