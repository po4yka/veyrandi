#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The typed "Pay in parts" terms. An empty fee or interest field is not entered; 0 is a valid value.
    struct NativePartsFields: Equatable {
        var count = 4
        var every = NativePartsInterval.month
        var first = Date()
        var fees = ""
        var interest = ""

        func terms(currency: Currency, locale: Locale) -> NativePayInParts? {
            guard let day = NativeFinancialDay.from(first) else { return nil }
            func money(_ text: String) -> Money? {
                text.trimmingCharacters(in: .whitespaces).isEmpty
                    ? nil : try? LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
            }
            return try? NativePayInParts(
                count: count, firstPayment: day, fees: money(fees), interest: money(interest), every: every)
        }
    }

    struct NativePartsSection: View {
        @Binding var enabled: Bool
        @Binding var fields: NativePartsFields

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
                    DatePicker(selection: $fields.first, displayedComponents: .date) { Text.shell("First payment") }
                    TextField(text: $fields.fees) { Text.shell("Fees in total") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.purchases.check.fees")
                    TextField(text: $fields.interest) { Text.shell("Interest in total") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.purchases.check.interest")
                }
            } footer: {
                if enabled {
                    Text.shell(
                        "Enter fees and interest as stated, 0 when there are none. The app does not estimate them.")
                }
            }
        }
    }

    /// The effects of a checked purchase. A line without a basis says why and how to fix it, never 0.
    struct NativePurchaseCheckLines: View {
        let check: NativePurchaseCheck
        let addRate: (NativeMissingRate) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                row("Envelope after") { envelope }
                row("Daily allowance after") { allowance }
                row("Work hours") { hours }
                row("Goal delay") { gap(.noGoal) }
                row("Similar purchases in 90 days") { similar }
                if let yearly = check.yearlyCost {
                    row("A year") {
                        if hidden { Text.shell("Amounts are hidden") } else { Text(verbatim: text.money(yearly)) }
                    }
                }
                if !hidden, case .value(let wait) = check.wait, let threshold = wait.threshold {
                    Text.shell("Your rule: wait \(wait.days) days at or above \(text.money(threshold))")
                }
                if let rate = check.missingRate(includingTotal: !hidden) {
                    NativeAddRateButton(rate: rate, action: addRate)
                }
            } header: {
                Text.shell("Before you buy")
            }
            if let parts = check.parts { NativePartsPreview(price: check.price, line: parts) }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private func row(_ title: LocalizedStringKey, @ViewBuilder value: () -> some View) -> some View {
            LabeledContent {
                value().monospacedDigit()
            } label: {
                Text.shell(title)
            }
        }

        @ViewBuilder private var envelope: some View {
            switch check.envelope {
            case .value(let value):
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if value.after.isNegative, let over = try? value.after.negated() {
                    Text.shell("Over by \(text.money(over))")
                } else {
                    Text.shell("\(text.money(value.after)) left in \(value.envelope.name)")
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        @ViewBuilder private var allowance: some View {
            switch check.allowance {
            case .value(let value):
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text.shell("\(text.money(value.perDay)) a day for \(value.days) days")
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        @ViewBuilder private var hours: some View {
            switch check.workHours {
            case .value(let value):
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text.shell("\(NativeOverviewInputText.number(value, locale: locale)) hours")
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        @ViewBuilder private var similar: some View {
            switch check.similar {
            case .value(let value):
                switch value.total {
                case .value(let total) where !hidden:
                    Text.shell("Purchases: \(value.count), \(text.money(total))")
                case .missingRate(let rate) where !hidden:
                    // The count stays; only the total is missing, and the caption names its rate.
                    VStack(alignment: .trailing) {
                        Text.shell("Purchases: \(value.count)")
                        NativeCheckGapText.total(rate, text)
                    }
                case .currencySettingsUnavailable where !hidden:
                    VStack(alignment: .trailing) {
                        Text.shell("Purchases: \(value.count)")
                        gap(.currencySettingsUnavailable)
                    }
                default: Text.shell("Purchases: \(value.count)")
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        func gap(_ reason: NativeCheckGap) -> Text { NativeCheckGapText.text(reason, text) }
    }

    /// The one fix for the lines that name a missing rate. VoiceOver also reads the pair that the editor starts with.
    struct NativeAddRateButton: View {
        let rate: NativeMissingRate
        let action: (NativeMissingRate) -> Void
        @Environment(\.nativeCurrencySession) private var session

        var body: some View {
            Button {
                action(rate)
            } label: {
                Text.shell("Add a rate")
            }
            .buttonStyle(.actionCapsule)
            .disabled(session?.isSaving != false || session?.isLoading != false)
            .accessibilityValue(Text.shell("\(rate.sources.first?.code ?? "") to \(rate.target.code)"))
            .accessibilityIdentifier("native.purchases.addRate")
        }
    }

    /// Pay now against pay in parts, the extra cost, and each payment.
    struct NativePartsPreview: View {
        let price: Money
        let line: NativeCheckLine<NativePayInPartsPreview>
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                switch line {
                case .value(let preview):
                    if !hidden {
                        Text.shell("Pay now \(text.money(price)) · In parts \(text.money(preview.totalPaid))")
                        LabeledContent {
                            Text(verbatim: text.money(preview.extraCost)).monospacedDigit()
                        } label: {
                            Text.shell("Extra cost")
                        }
                        ForEach(Array(preview.payments.enumerated()), id: \.offset) { _, payment in
                            LabeledContent {
                                Text(verbatim: text.money(payment.total)).monospacedDigit()
                            } label: {
                                Text(verbatim: text.day(payment.day))
                            }
                        }
                    }
                case .unavailable(let reason):
                    LabeledContent {
                        NativeCheckGapText.text(reason, text)
                    } label: {
                        Text.shell("Total paid")
                    }
                }
            } header: {
                Text.shell("Pay in parts")
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }
    }

    /// "Not available" with the fix, for a check line that has no basis.
    @MainActor enum NativeCheckGapText {
        static func text(_ reason: NativeCheckGap, _ text: NativePurchaseText) -> Text {
            switch reason {
            case .chooseCategory: Text.shell("Not available: Choose a category")
            case .noBudget: Text.shell("Not available: No budget covers this category")
            case .noCurrentPeriod: Text.shell("Not available: No budget period covers today")
            case .missingRate(let rate): notAvailable(rate, text)
            case .currencySettingsUnavailable: Text.shell("Currency settings could not be opened.")
            case .setPayBasis: Text.shell("Not available: Set a pay basis")
            case .noGoal: Text.shell("Not available: Goals have no monthly saving amount")
            case .parts(.enterFees): Text.shell("Not available: Enter fees or 0")
            case .parts(.enterInterest): Text.shell("Not available: Enter interest or 0")
            case .parts(.otherCurrency): Text.shell("Not available: Use the currency of the price")
            }
        }

        private static func notAvailable(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Not available: No \($0) to \($1) rate for \($2)") }
        }

        /// The reason in a footer with no row label: a missing rate names the wait as the thing that is not available.
        static func wait(_ reason: NativeCheckGap, _ text: NativePurchaseText) -> Text {
            guard case .missingRate(let rate) = reason else { return self.text(reason, text) }
            return caption(rate, text) { Text.shell("Wait not available: No \($0) to \($1) rate for \($2)") }
        }

        /// The budget preview of a Wallet draft, a caption with no row label.
        static func budget(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Budget not available: No \($0) to \($1) rate for \($2)") }
        }

        /// The similar purchases total that lacks a rate; the count of the line stays.
        static func total(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Total not available: No \($0) to \($1) rate for \($2)") }
        }

        /// The spent amount of a cap that lacks a rate.
        static func spent(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Spent not available: No \($0) to \($1) rate for \($2)") }
        }

        /// A caption from the sources, the target, and the day. VoiceOver reads the day in full.
        private static func caption(
            _ rate: NativeMissingRate, _ text: NativePurchaseText, _ phrase: (String, String, String) -> Text
        ) -> Text {
            let sources = text.sources(rate)
            return phrase(sources, rate.target.code, text.dayAndMonth(rate.asOf))
                .accessibilityLabel(phrase(sources, rate.target.code, text.spokenDayAndMonth(rate.asOf)))
        }
    }
#endif
