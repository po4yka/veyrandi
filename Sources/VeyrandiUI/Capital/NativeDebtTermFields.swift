#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDebtTermDraft: Equatable {
        var rate = ""
        var openingFees = ""
        var minimum = ""
        var priority = ""
        var pauses = false
        var pauseFrom: Date
        var pauseThrough: Date

        init(input: NativeDebtInput, locale: Locale, now: Date) {
            let today = NativeFinancialDay.display(input.opened) ?? now
            pauseFrom = input.repayment.pause.flatMap { NativeFinancialDay.display($0.start) } ?? today
            pauseThrough = input.repayment.pause.flatMap { NativeFinancialDay.display($0.end) } ?? today
            pauses = input.repayment.pause != nil
            priority =
                input.repayment.priority == DebtRepaymentTerms.defaultPriority ? "" : String(input.repayment.priority)
            rate =
                input.annualRate.map { NativeDebtRateInput.percentText($0, localeIdentifier: locale.identifier) } ?? ""
            openingFees = input.policy?.initialFees.map { Self.text($0, locale: locale) } ?? ""
            minimum = input.repayment.minimum.map { Self.text($0, locale: locale) } ?? ""
        }

        private static func text(_ money: Money, locale: Locale) -> String {
            money.amount.decimalValue.formatted(
                .number.locale(locale).grouping(.never).precision(.fractionLength(money.currency.minorUnits)))
        }

        func applied(to input: NativeDebtInput, locale: Locale) -> NativeDebtInput? {
            guard let currency = input.currency, let policy = input.policy else { return nil }
            var result = input
            do {
                var fees: Money?
                if policy.accrual == .datedTerms {
                    if !input.hasRateHistory {
                        result.annualRate = try NativeDebtRateInput.parse(rate, localeIdentifier: locale.identifier)
                    }
                    if !openingFees.isEmpty {
                        fees = try LocalizedMoneyInput.parse(openingFees, currency: currency, locale: locale)
                    }
                }
                result.policy = .init(dayCount: policy.dayCount, accrual: policy.accrual, initialFees: fees)
                let entered = priority.trimmingCharacters(in: .whitespaces)
                guard let order = entered.isEmpty ? DebtRepaymentTerms.defaultPriority : Int(entered)
                else { return nil }
                var pause: FinancialDateRange?
                if pauses {
                    guard let first = NativeFinancialDay.from(pauseFrom),
                        let last = NativeFinancialDay.from(pauseThrough)
                    else { return nil }
                    pause = try .init(start: first, end: last)
                }
                result.repayment = try .init(
                    minimum: minimum.isEmpty
                        ? nil : LocalizedMoneyInput.parse(minimum, currency: currency, locale: locale),
                    priority: order, pause: pause)
                return result
            } catch { return nil }
        }
    }

    struct NativeDebtTermFields: View {
        @Binding var input: NativeDebtInput
        @Binding var draft: NativeDebtTermDraft
        var focused: FocusState<String?>.Binding
        let linkableUnits: [(unit: AccountUnit, name: String)]
        let settled: Bool
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        @State private var replacement = NativeRetainedNameInput()
        @State private var editedField: String?

        var body: some View {
            Group { content }
                .onChange(of: focused.wrappedValue) { replacement.reset() }
                .onChange(of: hidden) { replacement.reset() }
        }

        @ViewBuilder private var content: some View {
            if input.policy?.accrual == .datedTerms {
                Group {
                    if !input.hasRateHistory {
                        field("Annual rate · %", text: $draft.rate, id: "native.debt.rate").disabled(settled)
                    }
                    LumenPicker(selection: dayCount) {
                        Text(verbatim: "ACT/365").tag(DepositDayCount.actual365)
                        Text(verbatim: "ACT/360").tag(DepositDayCount.actual360)
                        Text(verbatim: "30E/360").tag(DepositDayCount.thirtyE360)
                    } label: {
                        Text.shell("Day-count basis")
                    }
                    .disabled(settled).accessibilityIdentifier("native.debt.dayCount")
                    field("Opening fees", text: $draft.openingFees, id: "native.debt.openingFees").disabled(settled)
                }
            }
            Group {
                field("Minimum payment", text: $draft.minimum, id: "native.debt.minimum")
                field(
                    "Repayment order", prompt: "1 is first", text: $draft.priority, id: "native.debt.priority")
                Toggle(isOn: $draft.pauses) { Text.shell("Payment pause") }
                    .accessibilityIdentifier("native.debt.pause")
                if draft.pauses {
                    DatePicker(selection: $draft.pauseFrom, displayedComponents: .date) {
                        Text.shell("Payment pause from")
                    }
                    .accessibilityIdentifier("native.debt.pauseFrom")
                    DatePicker(selection: $draft.pauseThrough, displayedComponents: .date) {
                        Text.shell("Payment pause through")
                    }
                    .accessibilityIdentifier("native.debt.pauseThrough")
                }
                if !linkableUnits.isEmpty {
                    LumenPicker(selection: $input.linkedUnit) {
                        Text.shell("None").tag(ScopedReference<AccountUnit>?.none)
                        ForEach(linkableUnits, id: \.unit.id) { value in
                            Text(verbatim: value.name)
                                .tag(
                                    Optional(
                                        ScopedReference<AccountUnit>(
                                            spaceID: value.unit.metadata.spaceID, id: value.unit.id)))
                        }
                    } label: {
                        Text.shell("Linked account")
                    }
                    .disabled(settled)
                    .accessibilityIdentifier("native.debt.linked")
                }
            }
        }

        private var dayCount: Binding<DepositDayCount> {
            .init(
                get: { input.policy?.dayCount ?? .actual365 },
                set: { value in
                    input.policy = .init(
                        dayCount: value, accrual: input.policy?.accrual ?? .datedTerms,
                        initialFees: input.policy?.initialFees)
                })
        }

        private func field(
            _ title: LocalizedStringKey, prompt: LocalizedStringKey = "Optional", text: Binding<String>, id: String
        ) -> some View {
            let stacked = textSize.isAccessibilitySize
            let layout =
                stacked
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            return layout {
                Text.shell(title).layoutPriority(1)
                TextField(
                    text: Binding(
                        get: {
                            replacement.text(
                                text.wrappedValue, hidden: hidden,
                                focused: focused.wrappedValue == id && editedField == id)
                        },
                        set: { value in
                            if let updated = replacement.replace(
                                value, hidden: hidden, focused: focused.wrappedValue == id)
                            {
                                editedField = id
                                text.wrappedValue = updated
                            }
                        })
                ) { Text.shell(hidden ? "Amounts are hidden" : prompt).foregroundStyle(Lumen.secondaryInk) }
                .fieldKeyboard(.decimalPad).multilineTextAlignment(stacked ? .leading : .trailing).foregroundStyle(
                    Color.primary
                )
                .accessibilityLabel(Text.shell(title))
                .focused(focused, equals: id).accessibilityIdentifier(id)
            }
        }
    }
#endif
