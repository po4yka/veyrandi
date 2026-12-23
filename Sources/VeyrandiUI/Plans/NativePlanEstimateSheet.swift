#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanEstimateSheet: View {
        let plan: NativePlan
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var target: String
        @State private var ranged: Bool
        @State private var low: String
        @State private var high: String
        @State private var source: String
        @State private var observed: FinancialDate?
        @State private var validUntil: FinancialDate?
        @State private var confidence: NativePlanConfidence?
        @State private var reason = ""
        @State private var message: LocalizedStringKey?
        @State private var chosen: Currency?

        init(plan: NativePlan, locale: Locale) {
            self.plan = plan
            func text(_ value: Money?) -> String { value.map { NativePlanText.input($0, locale: locale) } ?? "" }
            _target = State(initialValue: text(plan.estimate))
            _ranged = State(initialValue: plan.quote.low != nil || plan.quote.high != nil)
            _low = State(initialValue: text(plan.quote.low))
            _high = State(initialValue: text(plan.quote.high))
            _source = State(initialValue: plan.quote.source ?? "")
            _observed = State(initialValue: plan.quote.observed)
            _validUntil = State(initialValue: plan.quote.validUntil)
            _confidence = State(initialValue: plan.quote.confidence)
        }

        private var quote: some View {
            Section {
                TextField(text: $source) { Text.shell("Source").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.plan.estimate.source")
                optionalDay("Observed on", $observed)
                optionalDay("Valid until", $validUntil)
                LumenPicker(selection: $confidence) {
                    Text.shell("None").tag(NativePlanConfidence?.none)
                    ForEach(NativePlanConfidence.allCases, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.confidence($0))).tag(Optional($0))
                    }
                } label: {
                    Text.shell("Confidence")
                }
            } header: {
                Text.shell("Quote")
            }
        }

        private var currency: Currency? { plan.currency ?? chosen }

        private func draftValues() -> [AnyHashable] {
            [
                target, ranged, low, high, source, observed as AnyHashable, validUntil as AnyHashable,
                confidence as AnyHashable, reason, chosen as AnyHashable,
            ]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues, title: "Estimate", message: message, save: save
            ) {
                if plan.costs.isEmpty {
                    Section {
                        NativeLifeAmountField(title: "Target", text: $target, identifier: "native.plan.estimate.target")
                        if plan.currency == nil {
                            NativePlanCurrencyPicker(selection: $chosen, extra: nil) {
                                target = ""
                                low = ""
                                high = ""
                            }
                        }
                    }
                }
                Section {
                    Toggle(isOn: $ranged) { Text.shell("Use a range") }
                        .accessibilityIdentifier("native.plan.estimate.range")
                    if ranged {
                        NativeLifeAmountField(title: "Lowest", text: $low, identifier: "native.plan.estimate.low")
                        NativeLifeAmountField(title: "Highest", text: $high, identifier: "native.plan.estimate.high")
                    }
                } footer: {
                    if ranged { Text.shell("The target is an assumption between the lowest and the highest price.") }
                }
                quote
                Section {
                    TextField(text: $reason, axis: .vertical) {
                        Text.shell("Why it changed").foregroundStyle(Lumen.secondaryInk)
                    }
                    .accessibilityIdentifier("native.plan.estimate.reason")
                } footer: {
                    Text.shell("Payments you recorded do not change.")
                }
                if !plan.revisions.isEmpty { revisions }
            }
        }

        private var revisions: some View {
            Section {
                ForEach(Array(plan.revisions.enumerated().reversed()), id: \.offset) { _, revision in
                    LabeledContent {
                        if let change = revision.change, hidden {
                            NativePlanAmount(value: change)
                        } else if let change = revision.change {
                            Text(verbatim: NativePlanText.signed(change, locale: locale)).monospacedDigit()
                        } else if let revised = revision.revised {
                            NativePlanAmount(value: revised)
                        } else {
                            Text.shell("Price not set")
                        }
                    } label: {
                        Text(verbatim: revision.changedAt.formatted(.dateTime.day().month().year().shown(in: locale)))
                        if let reason = revision.reason { Text(verbatim: reason) }
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text.shell("Revisions")
            }
        }

        @ViewBuilder private func optionalDay(
            _ title: LocalizedStringKey, _ value: Binding<FinancialDate?>
        ) -> some View {
            Toggle(
                isOn: Binding(
                    get: { value.wrappedValue != nil },
                    set: { value.wrappedValue = $0 ? ledger.financialDay(referenceDate) : nil })
            ) { Text.shell(title) }
            if let day = value.wrappedValue {
                DatePicker(
                    selection: Binding(
                        get: { NativeFinancialDay.display(day) ?? ledger.now() },
                        set: { value.wrappedValue = NativeFinancialDay.from($0) }),
                    displayedComponents: .date
                ) { Text.shell("Date") }
            }
        }

        private func money(_ text: String) throws -> Money? {
            let text = text.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return nil }
            guard let currency else { throw DomainValidationError.invalidValue("plan estimate currency") }
            return try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }

        private func save() async -> Bool {
            guard let life else { return false }
            let estimate: Money?
            let quote: NativePlanQuote
            do {
                estimate = plan.costs.isEmpty ? try money(target) : plan.estimate
                let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
                quote = NativePlanQuote(
                    source: trimmed.isEmpty ? nil : trimmed, observed: observed, validUntil: validUntil,
                    low: ranged ? try money(low) : nil, high: ranged ? try money(high) : nil, confidence: confidence)
            } catch {
                message = "Enter a valid amount."
                return false
            }
            if let today = ledger.financialDay(referenceDate), let observed, observed > today {
                message = "The observed day cannot be after today."
                return false
            }
            do {
                _ = try NativePlanEstimates.revise(
                    plan, estimate: estimate, quote: quote, reason: reason, at: ledger.now())
            } catch DomainValidationError.conflict {
                message = "Nothing changed."
                return false
            } catch {
                message =
                    """
                    Check the order: lowest, target, highest. \
                    The valid-until date cannot be before the observation date.
                    """
                return false
            }
            message = nil
            let reason = reason
            return await life.updatePlan(plan.id, at: ledger.now()) {
                $0 = try NativePlanEstimates.revise(
                    $0, estimate: estimate, quote: quote, reason: reason, at: ledger.now())
            }
        }
    }
#endif
