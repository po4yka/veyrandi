import Foundation
public import VeyrandiCore

extension NativePlanRecords {
    public static func candidates(  // swiftlint:disable:this function_parameter_count
        plan: NativePlan, book: NativeLifeBook, read: LedgerBook, stage: EntityID<PaymentStage>?,
        role: NativePlanPaymentRole, today: FinancialDate
    ) -> [NativeWaitCandidate] {
        let eligible = read.events.compactMap { event -> NativeWaitCandidate? in
            guard event.metadata.state.isActive, event.dates.financialDate <= today,
                let part = component(in: event, plan: plan, stage: stage, role: role)
            else { return nil }
            let left: Money
            do {
                left = try remaining(
                    for: part, event: event, plan: plan, plans: book.plans, stage: stage, role: role, book: read)
            } catch {
                NativeFailureLog.record("plan record candidate remaining", error)
                return nil
            }
            guard left.isPositive else { return nil }
            let name = part.counterparty.flatMap { ref in read.catalog.counterparties.first { $0.id == ref.id }?.name }
            return .init(event: event.id, day: event.dates.financialDate, amount: left, payee: name)
        }
        return Array(
            eligible.sorted { ($0.day, $0.event.rawValue.uuidString) > ($1.day, $1.event.rawValue.uuidString) }.prefix(
                50))
    }

    static func component(
        in event: LedgerEvent, plan: NativePlan, stage: EntityID<PaymentStage>?, role: NativePlanPaymentRole
    ) -> EventComponent? {
        if role == .payment, let stage, plan.waivedStages.contains(stage) { return nil }
        let refundable = plan.stages.first { $0.id == stage }?.refundable == true
        if role != .payment, !refundable { return nil }
        return event.components.first { part in
            guard part.metadata.state.isActive else { return false }
            switch role {
            case .payment: return part.purpose == (refundable ? .depositExposure : .expense)
            case .depositReturned: return part.purpose == .depositReturn
            case .depositRetained: return part.purpose == .retainedDeposit
            }
        }
    }

    static func remaining(  // swiftlint:disable:this function_parameter_count
        for part: EventComponent, event: LedgerEvent, plan: NativePlan, plans: [NativePlan],
        stage: EntityID<PaymentStage>?, role: NativePlanPaymentRole, book: LedgerBook
    ) throws -> Money {
        let otherLinks = plans.filter { $0.id != plan.id }.flatMap(\.payments)
        let left = try (otherLinks + plan.payments).filter { $0.component == part.id }
            .reduce(part.amount) { try $0.subtracting($1.amount) }
        guard role != .payment else { return left }
        guard let source = event.content.annotations.settles?.id,
            let deposit = book.events.first(where: { $0.id == source && $0.metadata.state.hasFinancialEffect }),
            let exposure = deposit.components.first(where: { $0.purpose == .depositExposure }),
            deposit.dates.financialDate <= event.dates.financialDate
        else { throw DomainValidationError.invalidValue("plan deposit source") }
        let payments = plan.payments.filter { $0.stage == stage }
        let zero = Money(.zero, currency: part.amount.currency)
        let paid = try payments.filter { $0.role == .payment && $0.event == source && $0.component == exposure.id }
            .reduce(zero) { try $0.adding($1.amount) }
        let outcomes = Set(
            book.events.filter {
                $0.content.annotations.settles?.id == source && $0.metadata.state.hasFinancialEffect
            }.map(\.id))
        let outstanding = try payments.filter { $0.role != .payment && outcomes.contains($0.event) }
            .reduce(paid) { try $0.subtracting($1.amount) }
        return left.amount <= outstanding.amount ? left : outstanding
    }
}
