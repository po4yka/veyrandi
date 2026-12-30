import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBudgetLimits {
    struct Envelope: Identifiable {
        let input: NativeBudgetEnvelopeInput
        var amount = ""
        var id: EntityID<BudgetRule> { input.ruleID }
    }
    var amount = ""
    var rollover = RolloverMode.none
    var cap = ""
    var envelopes: [Envelope] = []

    mutating func load(_ input: NativeBudgetInput, locale: Locale) {
        guard let plan = input.original else { return }
        amount = plan.schedule.limit.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        rollover = input.rollover
        cap = plan.schedule.rollover.cap.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        envelopes = input.envelopes.map { envelope in
            let value = plan.rules.first { $0.id == envelope.ruleID }?.limit
            return Envelope(input: envelope, amount: value.map { LocalizedMoneyInput.text($0, locale: locale) } ?? "")
        }
    }

    func total(currency: Currency, locale: Locale) -> Money? {
        let amounts = envelopes.compactMap { LocalizedMoneyInput.money($0.amount, currency: currency, locale: locale) }
        guard amounts.count == envelopes.count, amounts.allSatisfy(\.isPositive) else { return nil }
        return Money.totalIfRepresentable(amounts, currency: currency)
    }

    func issue(currency: Currency, locale: Locale, book: LedgerBook) -> Text? {
        if envelopes.isEmpty {
            if let issue = MacFormIssue.amount(amount, in: Text("Amount"), currency: currency, locale: locale) {
                return issue
            }
        } else {
            for row in envelopes {
                let name =
                    row.input.newCategoryName ?? book.catalog.categories.first { $0.id == row.input.categoryID }?.name
                    ?? ""
                if let issue = MacFormIssue.amount(
                    row.amount, in: name.isEmpty ? Text("Amount") : Text(verbatim: name), currency: currency,
                    locale: locale)
                {
                    return issue
                }
            }
        }
        if rollover != .none, !cap.isEmpty {
            return MacFormIssue.amount(
                cap, in: Text("Rollover limit"), currency: currency, locale: locale, allowsZero: true)
        }
        return nil
    }

    func apply(to input: inout NativeBudgetInput, locale: Locale) throws -> NativeBudgetAmounts {
        guard let currency = input.currency else { throw DomainValidationError.conflict }
        input.rollover = rollover
        input.envelopes = envelopes.map(\.input)
        let limit =
            envelopes.isEmpty
            ? LocalizedMoneyInput.money(amount, currency: currency, locale: locale)
            : total(currency: currency, locale: locale)
        guard let limit, limit.isPositive else { throw DomainValidationError.invalidValue("budget amount") }
        let ceiling =
            rollover == .none || cap.isEmpty
            ? nil : try LocalizedMoneyInput.parse(cap, currency: currency, locale: locale)
        var values: [EntityID<BudgetRule>: Money] = [:]
        for row in envelopes {
            values[row.id] = try LocalizedMoneyInput.parse(row.amount, currency: currency, locale: locale)
        }
        return NativeBudgetAmounts(limit: limit, cap: ceiling, envelopes: values)
    }
}

struct MacLimitFields: View {
    let read: FinancialEngineRead
    let currency: Currency
    @Binding var limits: MacBudgetLimits
    @Environment(\.locale) private var locale
    @State private var category = ""

    var body: some View {
        Section("Spending limit") {
            if limits.envelopes.isEmpty {
                TextField("Amount", text: $limits.amount).accessibilityIdentifier("planAmount")
            } else {
                LabeledContent("Total") {
                    LumenMoneyText(money: limits.total(currency: currency, locale: locale), size: .row)
                        .accessibilityIdentifier("budgetTotal")
                }
            }
            Picker("Rollover", selection: $limits.rollover) {
                Text("None").tag(RolloverMode.none)
                Text("Unspent money").tag(RolloverMode.positiveOnly)
                Text("Surplus and overspending").tag(RolloverMode.signed)
            }
            if limits.rollover != .none { TextField("Rollover limit", text: $limits.cap) }
        }
        Section("Envelopes") {
            ForEach($limits.envelopes) { $item in
                HStack {
                    TextField(text: $item.amount) {
                        Text(
                            verbatim: item.input.newCategoryName ?? read.ledger.catalog.categories.first {
                                $0.id == item.input.categoryID
                            }?.name ?? "")
                    }.accessibilityIdentifier("envelopeLimit")
                    Button("Remove", systemImage: "minus.circle") {
                        limits.envelopes.removeAll { $0.id == item.id }
                    }.labelStyle(.iconOnly).buttonStyle(.borderless)
                }
            }
            additions
        }
    }

    @ViewBuilder private var additions: some View {
        let options = NativeBudgetEnvelopeCategories.available(
            read: read, excluding: Set(limits.envelopes.map(\.input.categoryID)))
        if !options.isEmpty {
            Menu("Add envelope") {
                ForEach(options, id: \.id) { option in
                    Button {
                        limits.envelopes.append(.init(input: .init(categoryID: option.id)))
                    } label: {
                        Text(verbatim: option.name)
                    }
                }
            }
        }
        HStack {
            TextField("New category", text: $category).labelsHidden().onSubmit(add)
                .accessibilityIdentifier("envelopeCategory")
            Button("Add", systemImage: "plus", action: add).disabled(blank).accessibilityIdentifier("addEnvelope")
        }
    }

    private var blank: Bool { category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private func add() {
        guard !blank else { return }
        limits.envelopes.append(.init(input: .init(categoryID: .init(), newCategoryName: category)))
        category = ""
    }
}
