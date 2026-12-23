#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        @State private var date: Date
        @FocusState private var focused: String?

        init(kind: Kind, debtID: EntityID<Debt>, today: FinancialDate, now: Date) {
            self.kind = kind
            self.debtID = debtID
            self.today = today
            _date = State(initialValue: NativeFinancialDay.display(today) ?? now)
        }

        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var identifier: String { kind == .fee ? "native.debt.fee" : "native.debt.rateChange" }
        private var currency: Currency? { source?.debt.definition.principal.currency }
        private var amount: Money? {
            guard let currency else { return nil }
            return LocalizedMoneyInput.money(amountText, currency: currency, locale: locale)
        }
        private var rate: ExactDecimal? {
            NativeDebtRateInput.value(rateText, localeIdentifier: locale.identifier)
        }
        private var canReview: Bool {
            guard NativeFinancialDay.from(date) != nil else { return false }
            return kind == .fee ? amount?.isPositive == true : rate != nil
        }

        var body: some View {
            NativeDebtReviewSheet(
                title: kind == .fee ? "Add fee" : "Change rate", saved: "Debt saved", identifier: identifier,
                canReview: canReview, prepare: prepare,
                command: { .init(command: $0.prepared.command, expectedBasis: $0.prepared.expectedBasis) },
                refusal: refusal,
                onDiscard: {
                    operationID = UUID(); termID = .init()
                }, fields: { fields },
                review: reviewFacts)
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

        private struct Reviewed {
            let prepared: NativeDebtPrepared
            let day: FinancialDate
        }

        @ViewBuilder private func reviewFacts(_ reviewed: Reviewed) -> some View {
            Section {
                if kind == .fee {
                    NativeDebtAmountRow("Fee", amount, id: "\(identifier).review.amount")
                } else if let rate {
                    NativeDebtRateRow(rate: rate)
                }
                if let shown = NativeFinancialDay.display(reviewed.day) {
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

        private func prepare() throws -> Reviewed {
            guard let source, let read = ledger.financialRead, let chosen = NativeFinancialDay.from(date) else {
                throw DomainValidationError.conflict
            }
            guard chosen >= source.opened else { throw DomainValidationError.invalidValue("debt date") }
            let prepared: NativeDebtPrepared
            if kind == .fee, let amount {
                prepared = try NativeDebtAdjustmentPreparation.fee(
                    amount, date: chosen, source: source, operationID: operationID, read: read,
                    deviceID: ledger.deviceID, at: ledger.now())
            } else if let rate {
                prepared = try NativeDebtAdjustmentPreparation.rate(
                    rate, effective: chosen, termID: termID, source: source, operationID: operationID, read: read,
                    deviceID: ledger.deviceID, at: ledger.now())
            } else {
                throw DomainValidationError.conflict
            }
            return .init(prepared: prepared, day: chosen)
        }

        private func refusal(_ error: any Error) -> LocalizedStringKey? {
            switch error as? DomainValidationError {
            case .some(.invalidValue("debt date")): "The date precedes the opening."
            case .some(.debtBasisSettled): "Choose a date after the last repayment or waived amount."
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
                    Text(
                        verbatim: OverviewPresentation.percentage(
                            rate.decimalValue * 100, locale: locale, digits: 0...6)
                    )
                    .monospacedDigit().foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell("Annual rate").foregroundStyle(Color.primary)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.annualRate")
        }
    }
#endif
