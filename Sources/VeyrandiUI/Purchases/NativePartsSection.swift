#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePartsFields: Equatable {
        var count = 4
        var every = NativePartsInterval.month
        var first: Date?
        var fees = ""
        var interest = ""

        func issue(currency: Currency, locale: Locale) -> LocalizedStringKey? {
            func error(_ text: String) -> Bool {
                guard let value = LocalizedMoneyInput.money(text, currency: currency, locale: locale) else {
                    return true
                }
                return value.isNegative
            }
            if fees.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return "Enter fees, or 0 if there are none."
            }
            if error(fees) { return "Check the fees and decimal places for this currency." }
            if interest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return "Enter interest, or 0 if there is none."
            }
            if error(interest) { return "Check the interest and decimal places for this currency." }
            return nil
        }

        func terms(currency: Currency, locale: Locale, now: Date) -> NativePayInParts? {
            guard issue(currency: currency, locale: locale) == nil, let day = NativeFinancialDay.from(first ?? now)
            else { return nil }
            func money(_ text: String) -> Money? {
                text.trimmingCharacters(in: .whitespaces).isEmpty
                    ? nil : LocalizedMoneyInput.money(text, currency: currency, locale: locale)
            }
            return NativePayInParts.ifValid(
                count: count, firstPayment: day, fees: money(fees), interest: money(interest), every: every)
        }
    }

    struct NativePartsSection: View {
        @Binding var enabled: Bool
        @Binding var fields: NativePartsFields
        let now: Date
        let issue: LocalizedStringKey?

        var body: some View {
            Section {
                Toggle(isOn: $enabled) { Text.shell("Pay in parts") }
                if enabled {
                    Stepper(value: $fields.count, in: 2...120) {
                        switch fields.every {
                        case .month: Text.shell("\(fields.count) monthly payments")
                        case .week: Text.shell("\(fields.count) weekly payments")
                        }
                    }
                    Picker(selection: $fields.every) {
                        Text.shell("Every month").tag(NativePartsInterval.month)
                        Text.shell("Every week").tag(NativePartsInterval.week)
                    } label: {
                        Text.shell("Repeats")
                    }
                    .accessibilityIdentifier("native.purchases.check.partsEvery")
                    DatePicker(
                        selection: Binding(get: { fields.first ?? now }, set: { fields.first = $0 }),
                        displayedComponents: .date
                    ) { Text.shell("First payment") }
                    TextField(text: $fields.fees) { Text.shell("Fees in total").foregroundStyle(Lumen.secondaryInk) }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.purchases.check.fees")
                    TextField(text: $fields.interest) {
                        Text.shell("Interest in total").foregroundStyle(Lumen.secondaryInk)
                    }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.purchases.check.interest")
                }
            } footer: {
                if enabled {
                    if let issue { Text.shell(issue).accessibilityIdentifier("native.purchases.check.partsError") }
                }
            }
        }
    }

#endif
