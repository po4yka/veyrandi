#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeEntryForm {
        private var planCurrency: Currency? {
            guard let payment = entry.draft?.planPayment else { return nil }
            let plan = life?.book?.plans.first { $0.id == payment.plan }
            return plan?.stages.first { $0.id == payment.stage }?.amount.currency
        }

        private var units: [AccountUnit] {
            entry.book?.units.filter { unit in
                (planCurrency == nil || unit.currency == planCurrency) && unit.metadata.state.isActive
                    && entry.book?.accounts.contains(where: {
                        $0.id == unit.account.id && $0.metadata.state.isActive
                    }) == true
            } ?? []
        }
        func unit(_ ref: ScopedReference<AccountUnit>?) -> AccountUnit? {
            entry.book?.units.first { $0.id == ref?.id && $0.metadata.spaceID == ref?.spaceID }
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
            guard let amount = inputValue, amount.isPositive else { return nil }
            return amount
        }
        private var inputValue: Money? {
            guard let draft = entry.draft, let source = unit(draft.source) else { return nil }
            let currency = draft.foreignCurrency ?? source.currency
            var amount = LocalizedMoneyInput.money(draft.amountText, currency: currency, locale: inputLocale)
            if amount == nil, entry.defaults?.arithmetic == true,
                let value = NativeEntryArithmetic.evaluateIfAvailable(
                    draft.amountText, maximumFractionDigits: currency.minorUnits,
                    localeIdentifier: inputLocale.identifier)
            {
                let sum = Money(value, currency: currency)
                if sum.hasEntryPrecision { amount = sum }
            }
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
                    guard let date = entry.draft?.date else { return entry.instant(nil) }
                    return Calendar(identifier: .gregorian).date(
                        from: .init(year: date.year, month: date.month, day: date.day)) ?? entry.instant(nil)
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
                units: units, unitLabel: accountUnitLabel, inline: entry.inputMode == .amountFirst
            )
            .accessibilityIdentifier(identifier)
        }

        func accountUnitLabel(_ unit: AccountUnit) -> String {
            guard let book = entry.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
    }

    extension NativeEntryForm {
        private func formattedInput(_ raw: String, currency: Currency?, identifier: String) -> String? {
            guard !hidden, focusedField != identifier, let currency else { return nil }
            let label = LocalizedMoneyInput.grouped(raw, currency: currency, locale: inputLocale)
            if entry.inputMode == .amountFirst && identifier == "native.entry.amount" { return label }
            return label == raw && raw.count < 9 ? nil : label
        }

        @ViewBuilder private func currencyLabel(
            _ currency: Currency?, keyPath: WritableKeyPath<NativeEntryDraft, String>
        ) -> some View {
            if let currency {
                if keyPath == \.amountText, entry.draft?.planPayment == nil, entry.draft?.kind != .transfer,
                    unit(entry.draft?.source) != nil
                {
                    Button {
                        choosingCurrency = true
                    } label: {
                        Text(verbatim: currency.code).font(.subheadline.weight(.medium)).fixedSize()
                            .contentTransition(.opacity)
                            .animation(reduceMotion || hidden ? nil : Motion.settle(Motion.fast), value: currency)
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityLabel(Text.shell("Currency"))
                    .accessibilityValue(Text(verbatim: currency.code))
                    .accessibilityIdentifier("native.entry.currency")
                } else {
                    Text(verbatim: currency.code).fixedSize()
                }
            }
        }

        private func styledAmount(_ display: String, identifier: String) -> Text {
            guard entry.inputMode == .amountFirst, identifier == "native.entry.amount",
                !textSize.isAccessibilitySize,
                let fraction = display.range(of: inputLocale.decimalSeparator ?? ".")
            else { return Text(verbatim: display) }
            var value = AttributedString(display)
            if let range = value.range(of: String(display[fraction.lowerBound...]), options: .backwards) {
                value[range].font = Lumen.figureFont(24, weight: .semibold, relativeTo: .title2)
            }
            return Text(value)
        }

        private func amountDisplay(_ display: String, identifier: String, stacked: Bool) -> some View {
            ViewThatFits(in: .horizontal) {
                styledAmount(display, identifier: identifier).fixedSize().allowsHitTesting(false)
                Text(verbatim: display).font(.body).fixedSize().allowsHitTesting(false)
                ScrollView(.horizontal) {
                    Button {
                        focusedField = identifier
                    } label: {
                        Text(verbatim: display).font(.body).fixedSize()
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: stacked || widthClass == .regular ? .leading : .trailing)
            .accessibilityHidden(true)
        }

        private func fieldCurrency(_ keyPath: WritableKeyPath<NativeEntryDraft, String>) -> Currency? {
            (keyPath == \.amountText ? entry.draft?.foreignCurrency : nil)
                ?? unit(keyPath == \.receivedText ? entry.draft?.destination : entry.draft?.source)?.currency
                ?? (keyPath == \.amountText ? entry.draft?.amountCurrency : nil)
        }

        private func quickAmount(
            _ title: LocalizedStringKey, field: some View, currency: Currency?, wideValue: Bool
        ) -> some View {
            let compact = verticalSizeClass == .compact
            let currencyAbove = !compact && (textSize.isAccessibilitySize || wideValue)
            let layout =
                compact
                ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            return HStack(spacing: 8) {
                layout {
                    HStack {
                        Text.shell(title).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        if currencyAbove { Spacer(); currencyLabel(currency, keyPath: \.amountText) }
                    }
                    field.frame(minHeight: 44)
                        .overlay(alignment: .bottom) {
                            let active = amountInvalid || focusedField == "native.entry.amount"
                            Capsule()
                                .fill(amountInvalid ? Lumen.overspend : Lumen.tint(palette))
                                .frame(height: 2)
                                .scaleEffect(x: reduceMotion || active ? 1 : 0.35, y: 1, anchor: .leading)
                                .opacity(active ? 1 : 0)
                                .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: focusedField)
                                .accessibilityHidden(true)
                        }
                }
                if !currencyAbove { currencyLabel(currency, keyPath: \.amountText) }
            }
        }

        @ViewBuilder func amountField(
            _ title: LocalizedStringKey, keyPath: WritableKeyPath<NativeEntryDraft, String>, identifier: String
        ) -> some View {
            let raw = entry.draft?[keyPath: keyPath] ?? ""
            let input = projectedInput(keyPath, identifier: identifier)
            let masked = hidden && !raw.isEmpty && input.wrappedValue.isEmpty
            let currency = fieldCurrency(keyPath)
            let display = masked ? "••••" : formattedInput(raw, currency: currency, identifier: identifier)
            let large = keyPath == \.amountText && entry.inputMode == .amountFirst
            let wideValue = !masked && focusedField != identifier && raw.count > 9
            let stacked =
                verticalSizeClass != .compact
                && (large || textSize.isAccessibilitySize || widthClass == .regular || wideValue)
            let field = ZStack(alignment: .leading) {
                TextField(text: input, prompt: Text(verbatim: masked ? "" : "—")) {
                    Text.shell(title).foregroundStyle(Lumen.secondaryInk)
                }
                .keyboardType(keyboard(for: keyPath))
                .multilineTextAlignment(stacked || widthClass == .regular ? .leading : .trailing)
                .foregroundStyle(display == nil ? Color.primary : Color.clear)
                .accessibilityLabel(Text.shell(title))
                .accessibilityValue(Text.shell("Amount hidden"), isEnabled: masked)
                .accessibilityIdentifier(identifier)
                .focused($focusedField, equals: identifier).id(identifier)
                if let display { amountDisplay(display, identifier: identifier, stacked: stacked) }
            }
            .font(large ? Lumen.figureFont(34, weight: .bold, relativeTo: .largeTitle) : .body).monospacedDigit()
            if large {
                quickAmount(title, field: field, currency: currency, wideValue: wideValue)
                    .listRowInsets(quickInsets)
            } else {
                let layout =
                    stacked
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
                layout {
                    HStack {
                        Text.shell(title)
                        if stacked { Spacer(); currencyLabel(currency, keyPath: keyPath) }
                    }
                    field
                    if !stacked { currencyLabel(currency, keyPath: keyPath) }
                }
            }
            if keyPath == \.amountText { amountError }
        }

        private var amountInvalid: Bool {
            guard !hidden, let draft = entry.draft, !draft.amountText.isEmpty, unit(draft.source) != nil
            else { return false }
            return parsedInputAmount == nil
        }

        @ViewBuilder private var amountError: some View {
            if amountInvalid {
                Text.shell(
                    inputValue == nil
                        ? "Check the amount for the selected currency." : "Enter an amount greater than zero."
                )
                .font(.footnote).foregroundStyle(Color.primary)
                .accessibilityIdentifier("native.entry.amount.error")
            }
        }
    }
#endif
