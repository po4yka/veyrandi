#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A noncash waiver with a reason, or the reversal of one settlement with its linked cash.
    struct NativeDebtSettlementChangeForm: View {
        enum Kind { case waiver, reversal(EntityID<DebtSettlement>) }
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let kind: Kind
        let debtID: EntityID<Debt>
        let today: FinancialDate
        @State private var operationID = UUID()
        @State private var settlementID = EntityID<DebtSettlement>()
        @State private var principalText = ""
        @State private var interestText = ""
        @State private var feesText = ""
        @State private var reason = ""
        @State private var date: Date
        @FocusState private var focused: String?

        init(kind: Kind, debtID: EntityID<Debt>, today: FinancialDate) {
            self.kind = kind
            self.debtID = debtID
            self.today = today
            _date = State(initialValue: NativeFinancialDay.display(today) ?? Date())
        }

        private var source: DebtPlan? { ledger.book?.capital.debts.first { $0.debt.id == debtID } }
        private var isWaiver: Bool { if case .waiver = kind { true } else { false } }
        private var identifier: String { isWaiver ? "native.debt.waiver" : "native.debt.reversal" }
        private func parsed(_ text: String) -> Money? {
            guard let currency = source?.debt.definition.principal.currency else { return nil }
            return text.isEmpty
                ? Money(.zero, currency: currency)
                : try? LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }
        private var canReview: Bool {
            guard !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
            guard isWaiver else { return true }
            guard let first = parsed(principalText), let second = parsed(interestText), let last = parsed(feesText)
            else { return false }
            return first.isPositive || second.isPositive || last.isPositive
        }

        var body: some View {
            NativeDebtReviewSheet(
                title: isWaiver ? "Waive amount" : "Reverse settlement",
                saved: isWaiver ? "Waiver saved" : "Settlement reversed", identifier: identifier,
                canReview: canReview, prepare: prepare,
                command: { .init(command: $0.command, expectedBasis: $0.expectedBasis) }, refusal: refusal,
                onDiscard: {
                    operationID = UUID(); settlementID = .init()
                }, fields: { fields }, review: reviewFacts)
        }

        @ViewBuilder private var fields: some View {
            Section {
                if isWaiver {
                    NativeDebtMoneyField(
                        title: "Principal", text: $principalText, id: "\(identifier).principal", focused: $focused)
                    NativeDebtMoneyField(
                        title: "Interest", text: $interestText, id: "\(identifier).interest", focused: $focused)
                    NativeDebtMoneyField(title: "Fee", text: $feesText, id: "\(identifier).fees", focused: $focused)
                    DatePicker(
                        selection: $date, in: ...(NativeFinancialDay.display(today) ?? Date()),
                        displayedComponents: .date
                    ) { Text.shell("Date") }
                    .accessibilityIdentifier("\(identifier).date")
                }
                TextField(text: $reason, axis: .vertical) { Text.shell("Reason") }
                    .focused($focused, equals: "\(identifier).reason")
                    .accessibilityIdentifier("\(identifier).reason")
            }
        }

        private func reviewFacts(_ prepared: NativeDebtSettlementChangePrepared) -> some View {
            Section {
                let amounts = prepared.projection.settlement.settlement.amounts
                NativeDebtAmountRow("Principal", amounts.principal)
                NativeDebtAmountRow("Interest", amounts.interest)
                NativeDebtAmountRow("Fee", amounts.fees)
                LabeledContent {
                    Text(verbatim: prepared.review.reason).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Reason")
                }
                NativeDebtAmountRow(
                    "Remaining principal", exact: prepared.projection.after.principal,
                    id: "\(identifier).review.remaining")
                NativeDebtAmountRow("Accrued interest", exact: prepared.projection.after.interest)
                NativeDebtAmountRow("Debt fees", exact: prepared.projection.after.fees)
                cashRow(prepared)
            }
        }

        /// A waiver creates no cash movement. A reversal shows the account read after its event moves to Trash.
        @ViewBuilder private func cashRow(_ value: NativeDebtSettlementChangePrepared) -> some View {
            if let event = value.projection.event, let movement = event.movements.first,
                let balance = value.projection.balances.first(where: { $0.unit.id == movement.accountUnit.id }),
                case .anchored(let cash) = balance.basis
            {
                NativeDebtAmountRow("Account balance after", cash, id: "\(identifier).review.cash")
            } else {
                LabeledContent {
                    Text.shell("Unchanged").foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Account balances")
                }
            }
        }

        private func prepare() throws -> NativeDebtSettlementChangePrepared {
            guard let read = ledger.financialRead else { throw DomainValidationError.conflict }
            let context = NativeDebtSettlementChangePreparation.Context(
                read: read, deviceID: ledger.deviceID, operationID: operationID,
                instant: NativeFinancialDay.instant(referenceDate), cutoff: today,
                timeZoneIdentifier: TimeZone.current.identifier)
            switch kind {
            case .waiver:
                guard let chosen = NativeFinancialDay.from(date), let first = parsed(principalText),
                    let second = parsed(interestText), let last = parsed(feesText)
                else { throw DomainValidationError.conflict }
                return try NativeDebtSettlementChangePreparation.waiver(
                    debt: debtID, settlementID: settlementID, principal: first, interest: second, fees: last,
                    date: chosen, reason: reason, context: context)
            case .reversal(let settlement):
                return try NativeDebtSettlementChangePreparation.reversal(
                    debt: debtID, settlement: settlement, reason: reason, context: context)
            }
        }

        private func refusal(_ error: any Error) -> LocalizedStringKey? {
            switch error as? DomainValidationError {
            case .some(.debtWaiverExceedsOutstanding): "Enter amounts within the outstanding debt."
            case .some(.debtSettlementUnavailable): "This entry is unavailable."
            case .some(.debtWaiverBeforeSettlement): "Use a date on or after the last settlement."
            case .some(.invalidValue("debt waiver review")): "Use an open debt date on or before today."
            default: nil
            }
        }
    }
#endif
