#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A dated fee or a dated rate change. Both are noncash and leave account balances unchanged.
    struct NativeDebtAdjustmentForm: View {
        enum Kind { case fee, rate }
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        let kind: Kind
        let debtID: EntityID<Debt>
        let today: FinancialDate
        @State private var operationID = UUID()
        @State private var termID = EntityID<DebtTerms>()
        @State private var amountText = ""
        @State private var rateText = ""
        @State private var date = Date()
        @State private var day: FinancialDate?
        @FocusState private var focused: String?

        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var identifier: String { kind == .fee ? "native.debt.fee" : "native.debt.rateChange" }
        private var currency: Currency? { source?.debt.definition.principal.currency }
        private var amount: Money? {
            guard let currency else { return nil }
            return try? LocalizedMoneyInput.parse(amountText, currency: currency, locale: locale)
        }
        private var rate: ExactDecimal? { try? NativeDebtRateInput.parse(rateText, localeIdentifier: locale.identifier) }
        private var canReview: Bool {
            guard NativeFinancialDay.from(date) != nil else { return false }
            return kind == .fee ? amount?.isPositive == true : rate != nil
        }

        var body: some View {
            NativeDebtReviewSheet(
                title: kind == .fee ? "Add fee" : "Change rate", saved: "Debt saved", identifier: identifier,
                canReview: canReview, prepare: prepare, refusal: refusal,
                onDiscard: { operationID = UUID(); termID = .init() }, fields: { fields }, review: { reviewFacts })
        }

        @ViewBuilder private var fields: some View {
            Section {
                if kind == .fee {
                    NativeDebtMoneyField(
                        title: "Fee amount", text: $amountText, id: "\(identifier).amount", focused: $focused)
                } else {
                    NativeDebtMoneyField(
                        title: "Annual rate · %", text: $rateText, id: "\(identifier).rate", focused: $focused)
                }
                DatePicker(selection: $date, displayedComponents: .date) {
                    Text.shell(kind == .fee ? "Date" : "Effective date")
                }
                .accessibilityIdentifier("\(identifier).date")
            }
        }

        @ViewBuilder private var reviewFacts: some View {
            Section {
                if kind == .fee {
                    NativeDebtAmountRow("Fee", amount, id: "\(identifier).review.amount")
                } else if let rate {
                    NativeDebtRateRow(rate: rate)
                }
                if let shown = NativeFinancialDay.display(day ?? today) {
                    LabeledContent {
                        Text(shown, style: .date).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Date")
                    }
                }
                LabeledContent {
                    Text.shell("Unchanged").foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Account balances")
                }
            }
        }

        private func prepare() throws -> NativeDebtReviewCommand {
            guard let source, let read = ledger.financialRead, let chosen = NativeFinancialDay.from(date) else {
                throw DomainValidationError.conflict
            }
            guard chosen >= source.opened else { throw DomainValidationError.invalidValue("debt date") }
            day = chosen
            let prepared: NativeDebtPrepared
            if kind == .fee, let amount {
                prepared = try NativeDebtAdjustmentPreparation.fee(
                    amount, date: chosen, source: source, operationID: operationID, read: read,
                    deviceID: ledger.deviceID, at: Date())
            } else if let rate {
                prepared = try NativeDebtAdjustmentPreparation.rate(
                    rate, effective: chosen, termID: termID, source: source, operationID: operationID, read: read,
                    deviceID: ledger.deviceID, at: Date())
            } else {
                throw DomainValidationError.conflict
            }
            return .init(command: prepared.command, expectedBasis: prepared.expectedBasis)
        }

        private func refusal(_ error: any Error) -> LocalizedStringKey? {
            switch error as? DomainValidationError {
            case .some(.invalidValue("debt date")): "The date precedes the opening."
            case .some(.debtBasisSettled): "Choose a date after the last settlement."
            default: nil
            }
        }
    }

    struct NativeDebtRateRow: View {
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        let rate: ExactDecimal

        var body: some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else {
                    Text(verbatim: NativeDebtRateInput.percentText(rate, localeIdentifier: locale.identifier) + " %")
                        .monospacedDigit().foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell("Annual rate").foregroundStyle(Color.primary)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.annualRate")
        }
    }
#endif
