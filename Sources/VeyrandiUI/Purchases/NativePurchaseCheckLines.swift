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

        func terms(currency: Currency, locale: Locale, now: Date) -> NativePayInParts? {
            guard let day = NativeFinancialDay.from(first ?? now) else { return nil }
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
                    Text.shell(
                        "Enter fees and interest as stated, 0 when there are none. The app does not estimate them.")
                }
            }
        }
    }

    struct NativePurchaseCheckLines: View {
        let check: NativePurchaseCheck
        var similarRecords: [EntityID<LedgerEvent>] = []
        var setBudget: (() -> Void)?
        var setPayBasis: (() -> Void)?
        var setScenario: (() -> Void)?
        let addRate: (NativeMissingRate) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                if hidden {
                    if check.independence == .unavailable(.noIndependenceInputs) {
                        Text.shell("Amounts are hidden")
                    } else {
                        independence
                    }
                } else {
                    results
                }
                if let rate = check.missingRate(includingTotal: !hidden) {
                    if hidden { gap(.missingRate(rate)) }
                    NativeAddRateButton(rate: rate, action: addRate)
                }
                if !hidden || !similarRecords.isEmpty {
                    comparison
                }
                actions
            } header: {
                Text.shell("Before you buy")
            }
            if let parts = check.parts { NativePartsPreview(price: check.price, line: parts) }
        }

        @ViewBuilder private var results: some View {
            row("Envelope after") { envelope }
            row("Daily allowance after") { allowance }
            row("Time") { hours }
            if case .value(let value) = check.workHours, NativeLifeTimeValue.shown(value) != nil {
                NativeLifeShareText(hours: value)
            }
            row("Goal delay") { goalDelay }
            independence
            row("Saving time") { savingTime }
            ForEach(check.repeatedCosts, id: \.years) { cost in
                row(cost.years == 1 ? "A year" : "\(cost.years) years") {
                    Text(verbatim: text.money(cost.total))
                }
            }
            if case .value(let wait) = check.wait, let threshold = wait.threshold {
                Text.shell("Your rule: wait \(wait.days) days at or above \(text.money(threshold))")
            }
        }

        @ViewBuilder private var comparison: some View {
            if similarRecords.isEmpty {
                row("Similar purchases in 90 days") { similar }
            } else {
                NavigationLink {
                    NativeOverviewSourceRecords(eventIDs: Set(similarRecords), title: "Similar purchases")
                } label: {
                    row("Similar purchases in 90 days") { similar }
                }
                .accessibilityIdentifier("native.purchases.check.similar")
            }
        }

        @ViewBuilder private var actions: some View {
            if !hidden, check.envelope == .unavailable(.noBudget), let setBudget {
                Button(action: setBudget) { Text.shell("Set a budget") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.purchases.check.setBudget")
            }
            if check.workHours == .unavailable(.setPayBasis), let setPayBasis {
                Button(action: setPayBasis) { Text.shell("Set a pay basis") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.purchases.check.setPayBasis")
            }
            if check.independence == .unavailable(.noIndependenceInputs), let setScenario {
                Button(action: setScenario) { Text.shell("Set a scenario") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.purchases.check.setScenario")
            }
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
                if value.after.isNegative {
                    Text.shell("Over by \(text.money(value.after.negated()))")
                } else {
                    Text.shell("\(text.money(value.after)) left in \(value.envelope.name)")
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        @ViewBuilder private var allowance: some View {
            switch check.allowance {
            case .value(let value):
                if let short = value.shortBy {
                    Text.shell("\(text.money(value.perDay)) a day · Short by \(text.money(short))")
                } else {
                    Text.shell("\(text.money(value.before)) → \(text.money(value.perDay)) a day")
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        @ViewBuilder private var savingTime: some View {
            switch check.savingTime {
            case .value(let value):
                VStack(alignment: .trailing) {
                    Text.shell("\(NativeOverviewInputText.number(value.months, locale: locale)) months of saving")
                    Text.shell("At \(text.money(value.perMonth)) a month, the last 3 months")
                        .font(.caption).foregroundStyle(Lumen.secondaryInk)
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        @ViewBuilder private var goalDelay: some View {
            switch check.goalDelay {
            case .value(let value):
                VStack(alignment: .trailing) {
                    Text.shell("\(value.goal): \(value.days) days later")
                    Text.shell("At \(text.money(value.perDay)) a day")
                        .font(.caption).foregroundStyle(Lumen.secondaryInk)
                }
            case .unavailable(let reason): gap(reason)
            }
        }

        private var independence: some View {
            LabeledContent {
                switch check.independence {
                case .value:
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        NativeIndependenceText.line(check.independence, locale: locale).monospacedDigit()
                    }
                case .unavailable(.noIndependenceInputs): gap(.noIndependenceInputs)
                case .unavailable(let reason):
                    if hidden { Text.shell("Amounts are hidden") } else { gap(reason) }
                }
            } label: {
                Text.shell("Financial independence")
                if !hidden, case .value(let value) = check.independence {
                    Text(verbatim: NativeIndependenceText.assumptions(value.inputs, locale: locale))
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.purchases.check.independence")
        }

        @ViewBuilder private var hours: some View {
            switch check.workHours {
            case .value(let value):
                if let time = NativeLifeTimeValue.shown(value) {
                    Text(verbatim: Localizer(locale: locale).lifeOfYours(time))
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
                            Text(verbatim: text.money(preview.extraCost)).monospacedDigit().foregroundStyle(
                                Lumen.secondaryInk)
                        } label: {
                            Text.shell("Extra cost")
                        }
                        ForEach(Array(preview.payments.enumerated()), id: \.offset) { _, payment in
                            LabeledContent {
                                Text(verbatim: text.money(payment.total)).monospacedDigit().foregroundStyle(
                                    Lumen.secondaryInk)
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

    @MainActor enum NativeCheckGapText {
        static func text(_ reason: NativeCheckGap, _ text: NativePurchaseText) -> Text {
            switch reason {
            case .chooseCategory: Text.shell("Not available: Choose a category")
            case .noBudget: Text.shell("Not available: No budget covers this category")
            case .noCurrentPeriod: Text.shell("Not available: No budget period covers today")
            case .missingRate(let rate): notAvailable(rate, text)
            case .currencySettingsUnavailable: Text.shell("Currency settings could not be opened.")
            case .setPayBasis, .noGoal, .noSaving, .noSavingRate, .parts: savingText(reason)
            case .noIndependenceInputs, .independence: NativeIndependenceText.gap(reason)
            }
        }

        private static func savingText(_ reason: NativeCheckGap) -> Text {
            switch reason {
            case .noGoal: Text.shell("Not available: No goal")
            case .noSaving: Text.shell("Not available: No saving in the last 3 months")
            case .noSavingRate(let goal): Text.shell("Not available: No saving rate for \(goal)")
            case .parts(.enterFees): Text.shell("Not available: Enter fees or 0")
            case .parts(.enterInterest): Text.shell("Not available: Enter interest or 0")
            case .parts(.otherCurrency): Text.shell("Not available: Use the currency of the price")
            default: Text.shell("Not available: Set a pay basis")
            }
        }

        private static func notAvailable(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Not available: No \($0) to \($1) rate for \($2)") }
        }

        static func wait(_ reason: NativeCheckGap, _ text: NativePurchaseText) -> Text {
            guard case .missingRate(let rate) = reason else { return self.text(reason, text) }
            return caption(rate, text) { Text.shell("Wait not available: No \($0) to \($1) rate for \($2)") }
        }

        static func budget(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Budget not available: No \($0) to \($1) rate for \($2)") }
        }

        static func total(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Total not available: No \($0) to \($1) rate for \($2)") }
        }

        static func spent(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Spent not available: No \($0) to \($1) rate for \($2)") }
        }

        static func forecast(_ rate: NativeMissingRate, _ text: NativePurchaseText) -> Text {
            caption(rate, text) { Text.shell("Forecast not available: No \($0) to \($1) rate for \($2)") }
        }

        private static func caption(
            _ rate: NativeMissingRate, _ text: NativePurchaseText, _ phrase: (String, String, String) -> Text
        ) -> Text {
            let sources = text.sources(rate)
            return phrase(sources, rate.target.code, text.dayAndMonth(rate.asOf))
                .accessibilityLabel(phrase(sources, rate.target.code, text.spokenDayAndMonth(rate.asOf)))
        }
    }
#endif
