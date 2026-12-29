import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacDebtChange: View {
    enum Action {
        case fee, rate, waiver
        case reverse(EntityID<DebtSettlement>)

        var title: LocalizedStringKey {
            switch self {
            case .fee: "Add fee"
            case .rate: "Change rate"
            case .waiver: "Waive amount"
            case .reverse: "Reverse entry"
            }
        }
    }

    let review: MacCapitalReview
    let plan: DebtPlan
    let action: Action
    @Environment(\.locale) private var locale
    @State private var date = Date()
    @State private var principal = ""
    @State private var interest = ""
    @State private var fee = ""
    @State private var rate = ""
    @State private var reason = ""
    @State private var projection: DebtSettlementChangeProjection?

    private var currency: Currency { plan.debt.definition.principal.currency }
    private var hasReason: Bool { !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        MacCapitalForm(review: review, complete: canReview, prepare: prepare) { fields }
    }

    @ViewBuilder private var fields: some View {
        Section(action.title) {
            Text(verbatim: plan.debt.definition.name).font(Font.allo(.body, weight: .medium))
            Text(verbatim: currency.code)
            if case .reverse(let id) = action {
                if let old = plan.settlements.first(where: { $0.settlement.id == id }) {
                    MacFinancialDateText(day: old.date)
                    MacSettlementAmounts(amounts: old.settlement.amounts)
                }
            } else {
                DatePicker("Date", selection: $date, displayedComponents: .date)
            }
            switch action {
            case .rate: TextField("Annual rate (%)", text: $rate)
            case .fee: TextField("Fee", text: $fee)
            case .waiver:
                TextField("Principal", text: $principal)
                TextField("Interest", text: $interest)
                TextField("Fee", text: $fee)
                reasonField
            case .reverse: reasonField
            }
        }.disabled(review.ready)
        if review.ready {
            if let projection {
                Section("After changes") {
                    if case .waiver = action {
                        MacSettlementAmounts(amounts: projection.settlement.settlement.amounts)
                    }
                    MacDebtAmounts(position: projection.after)
                    if let unit = projection.event?.movements.first?.accountUnit,
                        let balance = projection.balances.first(where: { $0.unit.id == unit.id }),
                        case .anchored(let cash) = balance.basis
                    {
                        LabeledContent("Account balance after") {
                            LumenMoneyText(money: cash, size: .row).accessibilityIdentifier("debtBalanceAfter")
                        }
                    } else if projection.event == nil {
                        unchanged
                    } else {
                        Text("Some values are unavailable.")
                    }
                }
            } else {
                unchanged
            }
        }
    }

    private var unchanged: some View {
        LabeledContent("Account balances") { Text("Unchanged") }
    }

    private var reasonField: some View {
        TextField("Reason", text: $reason).accessibilityIdentifier("settlementReason")
    }

    private func money(_ text: String) -> Money? {
        text.isEmpty
            ? Money(.zero, currency: currency) : LocalizedMoneyInput.money(text, currency: currency, locale: locale)
    }

    private var canReview: Bool {
        switch action {
        case .reverse: hasReason
        case .rate: NativeDebtRateInput.value(rate, localeIdentifier: locale.identifier) != nil
        case .fee: money(fee)?.isPositive == true
        case .waiver:
            if let first = money(principal), let second = money(interest), let last = money(fee) {
                hasReason && (first.isPositive || second.isPositive || last.isPositive)
            } else {
                false
            }
        }
    }

    private func prepare() {
        let now = Date()
        review.refuse(nil)
        projection = nil
        do {
            let command = try makeCommand(now)
            review.prepare(at: now) { _, _ in command }
        } catch {
            let issue: LocalizedStringKey =
                switch error as? DomainValidationError {
                case .some(.debtBasisSettled): "Choose a date after the last repayment or waived amount."
                case .some(.debtWaiverExceedsOutstanding): "Enter amounts no larger than what is left to repay."
                case .some(.debtWaiverBeforeSettlement): "Use a date on or after the last repayment or waived amount."
                case .some(.invalidValue("debt date")): "The date precedes the opening."
                case .some(.invalidValue("debt waiver review")):
                    "Use a date from the day the debt opened through today."
                case .some(.conflict), .some(.expired): "The book changed. Reopen the editor."
                case .some(.precisionLoss): "Use fewer decimal places in the amounts."
                default: "The change could not be prepared. Reopen the editor and try again."
                }
            review.refuse(Text(issue))
        }
    }

    private func makeCommand(_ now: Date) throws -> LedgerCommand {
        let read = review.edit.source
        let device = review.session.deviceID
        let context = NativeDebtSettlementChangePreparation.Context(
            read: read, deviceID: device, operationID: UUID(), instant: now,
            cutoff: review.edit.today, timeZoneIdentifier: TimeZone.current.identifier)
        let prepared: NativeDebtSettlementChangePrepared
        switch action {
        case .reverse(let id):
            prepared = try NativeDebtSettlementChangePreparation.reversal(
                debt: plan.debt.id, settlement: id, reason: reason, context: context)
        case .waiver:
            guard let part = money(principal), let charge = money(interest), let fees = money(fee) else {
                throw DomainValidationError.conflict
            }
            prepared = try NativeDebtSettlementChangePreparation.waiver(
                debt: plan.debt.id, settlementID: .init(), principal: part, interest: charge, fees: fees,
                date: day(), reason: reason, context: context)
        case .fee:
            guard let value = money(fee) else { throw DomainValidationError.conflict }
            return try NativeDebtAdjustmentPreparation.fee(
                value, date: day(), source: plan, operationID: UUID(), read: read, deviceID: device, at: now
            ).command
        case .rate:
            let value = try NativeDebtRateInput.parse(rate, localeIdentifier: locale.identifier)
            return try NativeDebtAdjustmentPreparation.rate(
                value, effective: day(), termID: .init(), source: plan, operationID: UUID(), read: read,
                deviceID: device, at: now
            ).command
        }
        projection = prepared.projection
        return prepared.command
    }

    private func day() throws -> FinancialDate {
        guard let day = MacFinancialDateText.localDay(date), day >= plan.opened else {
            throw DomainValidationError.invalidValue("debt date")
        }
        return day
    }
}
