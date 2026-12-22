public import Foundation
public import VeyrandiCore

public struct NativeSubscriptionDue: Hashable, Sendable {
    public let day: FinancialDate
    public let earliest: FinancialDate
    public let amount: Money?
}

public struct NativeSubscriptionPaid: Hashable, Sendable {
    public let amount: Money
    public let day: FinancialDate
    public let unit: ScopedReference<AccountUnit>
    public let today: FinancialDate
    public let timeZoneIdentifier: String

    public init(
        amount: Money, day: FinancialDate, unit: ScopedReference<AccountUnit>, today: FinancialDate,
        timeZoneIdentifier: String
    ) {
        self.amount = amount; self.day = day; self.unit = unit; self.today = today
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

public enum NativeSubscriptionPayment {
    static let earlyDays = 7

    public static func due(
        _ plan: SubscriptionPlan, book: LedgerBook, on today: FinancialDate
    ) -> NativeSubscriptionDue? {
        do { return try dueCharge(plan, book: book, on: today) } catch { return nil }
    }

    static func dueCharge(
        _ plan: SubscriptionPlan, book: LedgerBook, on today: FinancialDate
    ) throws -> NativeSubscriptionDue? {
        guard plan.subscription.metadata.state.isActive, plan.horizon.start <= today,
            ![.paused, .ended].contains(NativeSubscriptionStatus.state(plan, on: today))
        else { return nil }
        let range = try FinancialDateRange(start: plan.horizon.start, end: min(today, plan.horizon.end))
        let dates = try plan.chargeDates(in: range)
        guard let day = dates.last else { return nil }
        let early = try day.adding(days: -earlyDays)
        let afterPrevious = try dates.dropLast().last.map { try $0.adding(days: 1) }
        let earliest = max(early, afterPrevious ?? early)
        let linked = Set(book.effectiveActualLinks(for: plan).map(\.actual.id))
        let paid = book.events.contains { event in
            event.metadata.state.hasFinancialEffect && event.dates.financialDate >= earliest
                && event.components.contains { linked.contains($0.id) }
        }
        guard !paid else { return nil }
        return .init(day: day, earliest: earliest, amount: plan.terms(on: day)?.charge.target)
    }

    public static func units(
        _ plan: SubscriptionPlan, book: LedgerBook, currency: Currency
    ) -> [AccountUnit] {
        let preferred = plan.subscription.profile.paymentAccount?.id
        let open = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        return book.units.filter {
            $0.metadata.state.isActive && $0.currency == currency && open.contains($0.account.id)
        }
        .sorted { ($0.account.id == preferred ? 0 : 1) < ($1.account.id == preferred ? 0 : 1) }
    }

    public static func suggestedUnit(
        _ plan: SubscriptionPlan, book: LedgerBook, currency: Currency
    ) -> ScopedReference<AccountUnit>? {
        let units = units(plan, book: book, currency: currency)
        let preferred = plan.subscription.profile.paymentAccount?.id
        guard let unit = units.first(where: { $0.account.id == preferred }) ?? (units.count == 1 ? units.first : nil)
        else { return nil }
        return .init(spaceID: book.spaceID, id: unit.id)
    }

    public static func prepare(
        _ plan: SubscriptionPlan, paid: NativeSubscriptionPaid, read: FinancialEngineRead, deviceID: UUID,
        at instant: Date
    ) throws -> NativeEntryPrepared {
        let entry = try record(plan, paid: paid, read: read, deviceID: deviceID, at: instant)
        guard let component = component(of: entry) else {
            throw DomainValidationError.missingReference("subscription payment")
        }
        let recorded = try read.ledger.applying(entry.command, at: instant).book
        let linked = try plan.changingChargeLink(component, linked: true, book: recorded, on: paid.today, at: instant)
        let review = try ReviewedSubscriptionOwner(
            plan: linked, original: plan, basis: read.basis, cutoff: paid.today,
            timeZoneIdentifier: paid.timeZoneIdentifier, preparedAt: instant)
        let owner = ExpectedLedgerRevision(
            target: .subscription(.init(spaceID: read.ledger.spaceID, id: plan.subscription.id)),
            revision: plan.subscription.metadata.revision)
        let digest = try CommandFingerprint.digest([
            entry.command.identity.payloadDigest,
            NativeSubscriptionPreparation.digest(review, deviceID: deviceID),
        ])
        let command = try LedgerCommand(
            identity: .init(
                operationID: entry.command.identity.operationID, payloadDigest: digest,
                expectedRevisions: entry.command.identity.expectedRevisions + [owner]),
            operations: entry.command.operations + [.reviewedSubscription(review)], authorDeviceID: deviceID,
            detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, basis: entry.basis, units: entry.units)
    }

    static func record(
        _ plan: SubscriptionPlan, paid: NativeSubscriptionPaid, read: FinancialEngineRead, deviceID: UUID,
        at instant: Date
    ) throws -> NativeEntryPrepared {
        var draft = NativeEntryDraft(spaceID: read.ledger.spaceID, date: paid.day, kind: .expense)
        draft.source = paid.unit
        draft.category = plan.subscription.profile.category
        draft.counterparty = plan.subscription.counterparty
        if plan.subscription.counterparty == nil { draft.note = plan.subscription.name }
        return try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: paid.amount), read: read, deviceID: deviceID, instant: instant)
    }

    static func component(of prepared: NativeEntryPrepared) -> EntityID<EventComponent>? {
        for operation in prepared.command.operations {
            if case .event(let event) = operation { return event.components.first?.id }
        }
        return nil
    }
}

extension NativeSubscriptionStatus {
    public static func suggestedCharges(
        _ plan: SubscriptionPlan, book: LedgerBook, through day: FinancialDate
    ) -> [(event: LedgerEvent, component: EventComponent)] {
        let start: FinancialDate
        do {
            start = try plan.horizon.start.adding(days: -NativeSubscriptionPayment.earlyDays)
        } catch {
            start = plan.horizon.start
        }
        return chargeChoices(plan, book: book, through: day).filter { choice in
            guard choice.event.dates.financialDate >= start else { return false }
            if plan.subscription.counterparty != nil { return true }
            guard choice.component.purpose != .refund else { return false }
            return plan.terms.contains { terms in
                terms.metadata.state.hasFinancialEffect && terms.effective.contains(choice.event.dates.financialDate)
                    && terms.charge.admits(choice.component.amount)
            }
        }
    }
}

extension EstimateRange {
    func admits(_ money: Money) -> Bool {
        let values = [low, target, high].compactMap { $0 }
        guard let first = values.first, first.currency == money.currency else { return false }
        let lowest = values.map(\.amount).min() ?? first.amount
        let highest = values.map(\.amount).max() ?? first.amount
        return money.amount >= lowest && money.amount <= highest
    }
}
