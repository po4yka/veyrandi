#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeEntryForm {
        private var planCurrency: Currency? {
            guard let payment = entry.draft?.planPayment else { return nil }
            let plan = life?.book?.plans.first { $0.id == payment.plan }
            return plan?.stages.first { $0.id == payment.stage }?.amount.currency
        }

        private var units: [AccountUnit] {
            entry.ledger.book?.units.filter { unit in
                (planCurrency == nil || unit.currency == planCurrency) && unit.metadata.state.isActive
                    && entry.ledger.book?.accounts.contains(where: {
                        $0.id == unit.account.id && $0.metadata.state.isActive
                    }) == true
            } ?? []
        }
        func unit(_ ref: ScopedReference<AccountUnit>?) -> AccountUnit? {
            entry.ledger.book?.units.first { $0.id == ref?.id && $0.metadata.spaceID == ref?.spaceID }
        }
        var crossCurrency: Bool {
            guard let source = unit(entry.draft?.source), let destination = unit(entry.draft?.destination) else {
                return false
            }
            return source.currency != destination.currency
        }
        var inputLocale: Locale { .init(identifier: entry.draft?.inputLocaleIdentifier ?? locale.identifier) }
        var rates: [ExchangeRateBasis] { currencySession?.value?.activeRates ?? [] }
        var parsedInputAmount: Money? {
            guard let draft = entry.draft, let source = unit(draft.source) else { return nil }
            let currency = draft.foreignCurrency ?? source.currency
            var amount = LocalizedMoneyInput.amount(draft.amountText, currency: currency, locale: inputLocale)
            if amount == nil, entry.defaults?.arithmetic == true,
                let value = NativeEntryArithmetic.evaluateIfAvailable(
                    draft.amountText, maximumFractionDigits: currency.minorUnits,
                    localeIdentifier: inputLocale.identifier)
            {
                let sum = Money(value, currency: currency)
                if sum.hasEntryPrecision { amount = sum }
            }
            guard let amount, amount.isPositive else { return nil }
            return amount
        }
        var parsedAmounts: NativeEntryAmounts? {
            guard let draft = entry.draft, let source = unit(draft.source), let amount = parsedInputAmount else {
                return nil
            }
            do {
                guard draft.kind == .transfer else {
                    guard amount.currency != source.currency else { return .init(amount: amount) }
                    return .init(
                        amount: amount,
                        rate: try NativeEntryRate.basis(
                            for: draft, source: amount.currency, destination: source.currency, rates: rates,
                            locale: inputLocale))
                }
                guard let destination = unit(draft.destination) else { return nil }
                let received =
                    crossCurrency
                    ? try LocalizedMoneyInput.parse(
                        draft.receivedText, currency: destination.currency, locale: inputLocale)
                    : nil
                let fee =
                    draft.feeText.isEmpty
                    ? nil : try LocalizedMoneyInput.parse(draft.feeText, currency: source.currency, locale: inputLocale)
                let rate =
                    crossCurrency
                    ? try NativeEntryRate.basis(
                        for: draft, source: source.currency, destination: destination.currency, rates: [],
                        locale: inputLocale) : nil
                return .init(amount: amount, received: received, fee: fee, rate: rate)
            } catch { return nil }
        }

        func binding<Value>(_ keyPath: WritableKeyPath<NativeEntryDraft, Value>, fallback: Value) -> Binding<
            Value
        > {
            Binding(
                get: { entry.draft?[keyPath: keyPath] ?? fallback },
                set: { value in
                    entry.updateInput { $0[keyPath: keyPath] = value }
                })
        }
        var dateBinding: Binding<Date> {
            Binding(
                get: {
                    guard let date = entry.draft?.date else { return Date() }
                    return Calendar(identifier: .gregorian).date(
                        from: .init(year: date.year, month: date.month, day: date.day)) ?? Date()
                },
                set: { value in
                    let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: value)
                    guard let year = parts.year, let month = parts.month, let day = parts.day,
                        let date = FinancialDate.ifValid(year: year, month: month, day: day)
                    else { return }
                    entry.updateInput { $0.date = date }
                })
        }
        func accountPicker(
            _ title: LocalizedStringKey, selection: WritableKeyPath<NativeEntryDraft, ScopedReference<AccountUnit>?>,
            identifier: String
        ) -> some View {
            NativeAccountUnitPicker(
                title: title, placeholder: "Choose account", selection: binding(selection, fallback: nil),
                units: units, unitLabel: accountUnitLabel
            )
            .accessibilityIdentifier(identifier)
        }

        private func accountUnitLabel(_ unit: AccountUnit) -> String {
            guard let book = entry.ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
        func amountField(
            _ title: LocalizedStringKey, keyPath: WritableKeyPath<NativeEntryDraft, String>, identifier: String
        ) -> some View {
            LabeledContent {
                HStack {
                    TextField(text: projectedInput(keyPath, identifier: identifier)) {
                        Text.shell(title).foregroundStyle(Lumen.secondaryInk)
                    }
                    .keyboardType(keyboard(for: keyPath)).multilineTextAlignment(.trailing)
                    .accessibilityIdentifier(identifier)
                    .focused($focusedField, equals: identifier).id(identifier)
                    Text(
                        verbatim: (keyPath == \.amountText ? entry.draft?.foreignCurrency?.code : nil)
                            ?? unit(keyPath == \.receivedText ? entry.draft?.destination : entry.draft?.source)?
                            .currency.code ?? (keyPath == \.amountText ? entry.draft?.amountCurrency?.code : nil) ?? ""
                    )
                    .foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .labeledContentStyle(NativeEntryCompactLabeledContentStyle())
        }
    }
#endif
