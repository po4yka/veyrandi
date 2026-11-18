import Foundation
import VeyrandiApplication
import VeyrandiCore

struct PurchaseWireMoney: Codable {
    let amount: String
    let currency: String
    init(_ value: Money) { amount = value.amount.canonicalString; currency = value.currency.code }
    func value() throws -> Money { try Money(amount, currency: Currency(code: currency)) }
}

/// The stored list as a set. A list that repeats an item is a damaged record: a repeat names no second item, and
/// reading it as one would hide the damage.
private func purchaseUnique<Item: Hashable>(_ items: [Item]) throws -> Set<Item> {
    let set = Set(items)
    guard set.count == items.count else { throw LedgerPersistenceError.invalidArchive }
    return set
}

struct PurchaseWireWait: Codable {
    let id: UUID
    let plan: UUID
    let name: String
    let price: PurchaseWireMoney
    let category: UUID?
    let payee: String
    let startedAt: Date
    let endsAt: Date
    let tierDays: Int
    let timeZone: String
    let desireAtStart: Int?
    let desireAtDecision: Int?
    let note: String
    /// `bought`, `skipped`, `removed`, or nil while waiting.
    let outcome: String?
    let boughtEvent: UUID?
    let decidedAt: Date?
    let partsCount: Int?
    let partsFirst: LedgerWireDay?
    let partsFees: PurchaseWireMoney?
    let partsInterest: PurchaseWireMoney?
    let partsEvery: String?
    let rejected: [UUID]
    let reasons: [String]
    let decisionReasons: [String]
    let movedAllocation: UUID?
    let movedAmount: PurchaseWireMoney?

    init(_ value: NativePurchaseWait) {
        id = value.id; plan = value.plan; name = value.name; price = .init(value.price)
        category = value.category?.rawValue
        payee = value.payee; startedAt = value.startedAt; endsAt = value.endsAt; tierDays = value.tierDays
        timeZone = value.timeZoneIdentifier; desireAtStart = value.desireAtStart
        desireAtDecision = value.desireAtDecision; note = value.note; decidedAt = value.decidedAt
        partsCount = value.parts?.count; partsFirst = value.parts.map { LedgerWireDay($0.firstPayment) }
        partsFees = value.parts?.fees.map(PurchaseWireMoney.init)
        partsInterest = value.parts?.interest.map(PurchaseWireMoney.init)
        partsEvery = value.parts?.every.rawValue
        rejected = value.rejected.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        reasons = value.reasons.map(\.rawValue).sorted()
        decisionReasons = value.decisionReasons.map(\.rawValue).sorted()
        movedAllocation = value.movedToGoal?.allocation.rawValue
        movedAmount = value.movedToGoal.map { PurchaseWireMoney($0.amount) }
        switch value.outcome {
        case .bought(let event): outcome = "bought"; boughtEvent = event?.rawValue
        case .skipped: outcome = "skipped"; boughtEvent = nil
        case .removed: outcome = "removed"; boughtEvent = nil
        case nil: outcome = nil; boughtEvent = nil
        }
    }

    /// The stored end is read back and not calculated again, so new time zone data cannot make the book unreadable.
    /// A field group that is stored in part, a desire outside 1 to 5, and an end before the start are damage.
    func value() throws -> NativePurchaseWait {
        let desires = [desireAtStart, desireAtDecision].compactMap { $0 }
        guard desires.allSatisfy((1...5).contains), endsAt >= startedAt else {
            throw LedgerPersistenceError.invalidArchive
        }
        var start = try NativePurchaseWait(
            id: id, plan: plan, name: name, price: price.value(), category: category.map { .init($0) }, payee: payee,
            startedAt: startedAt, tierDays: tierDays, timeZoneIdentifier: timeZone, desireAtStart: desireAtStart,
            note: note, endsAt: endsAt)
        start.parts = try parts()
        start.rejected = try purchaseUnique(rejected.map { .init($0) })
        func words(_ values: [String]) throws -> Set<NativeWaitReason> {
            try purchaseUnique(
                values.map { word in
                    guard let reason = NativeWaitReason(rawValue: word) else {
                        throw LedgerPersistenceError.invalidArchive
                    }
                    return reason
                })
        }
        start.reasons = try words(reasons)
        start.decisionReasons = try words(decisionReasons)
        switch (movedAllocation, movedAmount) {
        case (let allocation?, let amount?):
            start.movedToGoal = .init(allocation: .init(allocation), amount: try amount.value())
        case (nil, nil): break
        default: throw LedgerPersistenceError.invalidArchive
        }
        let result: NativeWaitOutcome?
        switch (outcome, boughtEvent) {
        case ("bought", let event): result = .bought(event: event.map { .init($0) })
        case ("skipped", nil): result = .skipped
        case ("removed", nil): result = .removed
        case (nil, nil): result = nil
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .restored(
            start, endsAt: endsAt, outcome: result, decidedAt: decidedAt, desireAtDecision: desireAtDecision)
    }

    /// The terms of "Pay in parts": the count, the first day, and the interval together, or none of the five fields.
    private func parts() throws -> NativePayInParts? {
        guard let partsCount, let partsFirst, let every = partsEvery.flatMap(NativePartsInterval.init) else {
            guard partsCount == nil, partsFirst == nil, partsEvery == nil, partsFees == nil, partsInterest == nil
            else { throw LedgerPersistenceError.invalidArchive }
            return nil
        }
        return try NativePayInParts(
            count: partsCount, firstPayment: partsFirst.value(), fees: partsFees?.value(),
            interest: partsInterest?.value(), every: every)
    }
}

struct PurchaseWireReview: Codable {
    let event: UUID
    let answer: String?
    let reason: String
    let answeredOn: LedgerWireDay?
    let returnBy: LedgerWireDay?
    let refunded: Bool
    let refunds: [UUID]

    init(_ value: NativePurchaseReview) {
        event = value.event.rawValue; answer = value.answer?.rawValue; reason = value.reason
        answeredOn = value.answeredOn.map(LedgerWireDay.init); returnBy = value.returnBy.map(LedgerWireDay.init)
        refunded = value.refunded; refunds = value.refunds.map(\.rawValue)
    }

    func value() throws -> NativePurchaseReview {
        let answer = try self.answer.map { text in
            guard let value = NativeWorthAnswer(rawValue: text) else { throw LedgerPersistenceError.invalidArchive }
            return value
        }
        _ = try purchaseUnique(refunds)
        return .init(
            event: .init(event), answer: answer, reason: reason, answeredOn: try answeredOn?.value(),
            returnBy: try returnBy?.value(), refunded: refunded, refunds: refunds.map { .init($0) })
    }
}

struct PurchaseWireRule: Codable {
    /// `wait` or a cap period.
    let kind: String
    let amount: PurchaseWireMoney
    let category: UUID?
    /// The days of a wait; a cap has none.
    let days: Int?

    init(_ value: NativeCommitmentRule) {
        switch value {
        case .waitAtOrAbove(let money, let days):
            kind = "wait"; amount = .init(money); category = nil; self.days = days
        case .cap(let id, let period, let limit):
            kind = period.rawValue; amount = .init(limit); category = id.rawValue; days = nil
        }
    }

    func value() throws -> NativeCommitmentRule {
        if kind == "wait" {
            guard let days, NativeCommitmentRule.waitDaysRange.contains(days) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return .waitAtOrAbove(try amount.value(), days: days)
        }
        guard let period = NativeCapPeriod(rawValue: kind), let category else {
            throw LedgerPersistenceError.invalidArchive
        }
        return .cap(category: .init(category), period: period, limit: try amount.value())
    }
}

struct PurchaseWireCommitment: Codable {
    let id: UUID
    let rule: PurchaseWireRule
    let paused: Bool
    /// Nil for a pending delete. A pending change always stores `pendingPaused` and `pendingAt` together; a record
    /// with only one of them, or a rule without them, is damaged.
    let pendingRule: PurchaseWireRule?
    let pendingPaused: Bool?
    let pendingAt: Date?

    init(_ value: NativeSpendingCommitment) {
        id = value.id; rule = .init(value.rule); paused = value.paused
        pendingRule = value.pending?.rule.map(PurchaseWireRule.init); pendingPaused = value.pending?.paused
        pendingAt = value.pending?.effectiveAt
    }

    func value() throws -> NativeSpendingCommitment {
        let pending: NativeCommitmentChange?
        switch (pendingAt, pendingPaused) {
        case (let instant?, let paused?):
            pending = .init(rule: try pendingRule?.value(), paused: paused, effectiveAt: instant)
        case (nil, nil) where pendingRule == nil: pending = nil
        default: throw LedgerPersistenceError.invalidArchive
        }
        return .init(id: id, rule: try rule.value(), paused: paused, pending: pending)
    }
}

struct PurchaseWireChallenge: Codable {
    let id: UUID
    let name: String
    let start: LedgerWireDay
    let end: LedgerWireDay
    let categories: [UUID]
    let payees: [UUID]
    let tags: [UUID]
    let allowance: PurchaseWireMoney

    init(_ value: NativeSpendingChallenge) {
        id = value.id; name = value.name; start = .init(value.period.start); end = .init(value.period.end)
        categories = value.categories.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        payees = value.payees.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        tags = value.tags.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        allowance = .init(value.allowance)
    }

    func value() throws -> NativeSpendingChallenge {
        try .init(
            id: id, name: name, period: .init(start: start.value(), end: end.value()),
            categories: purchaseUnique(categories.map { .init($0) }),
            payees: purchaseUnique(payees.map { .init($0) }), tags: purchaseUnique(tags.map { .init($0) }),
            allowance: allowance.value())
    }
}

struct PurchaseWireCapture: Codable {
    let id: String
    let amount: PurchaseWireMoney
    let merchant: String
    let card: String
    let capturedAt: Date
    let timeZone: String
    /// `pending`, `confirmed`, or `rejected`.
    let state: String
    let event: UUID?

    init(_ value: NativeWalletCapture) {
        id = value.id; amount = .init(value.amount); merchant = value.merchant; card = value.card
        capturedAt = value.capturedAt; timeZone = value.timeZoneIdentifier
        switch value.state {
        case .pending: state = "pending"; event = nil
        case .confirmed(let id): state = "confirmed"; event = id.rawValue
        case .rejected: state = "rejected"; event = nil
        }
    }

    func value() throws -> NativeWalletCapture {
        let state: NativeWalletCaptureState
        switch (self.state, event) {
        case ("pending", nil): state = .pending
        case ("confirmed", let event?): state = .confirmed(.init(event))
        case ("rejected", nil): state = .rejected
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            amount: amount.value(), merchant: merchant, card: card, capturedAt: capturedAt,
            timeZoneIdentifier: timeZone, state: state, id: id)
    }
}

struct PurchaseWireBook: Codable {
    let waits: [PurchaseWireWait]
    let reviews: [PurchaseWireReview]
    let commitments: [PurchaseWireCommitment]
    let challenges: [PurchaseWireChallenge]
    let captures: [PurchaseWireCapture]
    let reviewCategories: [UUID]
    let smallThreshold: PurchaseWireMoney?
    let payPerHour: PurchaseWireMoney?
    let waitTiers: [PurchaseWireTier]
    let payJob: UUID?
    let revision: UInt64

    init(_ value: NativePurchaseBook) {
        waits = value.waits.map(PurchaseWireWait.init); reviews = value.reviews.map(PurchaseWireReview.init)
        commitments = value.commitments.map(PurchaseWireCommitment.init)
        challenges = value.challenges.map(PurchaseWireChallenge.init)
        captures = value.captures.map(PurchaseWireCapture.init)
        reviewCategories = value.settings.reviewCategories.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        smallThreshold = value.settings.smallPurchaseThreshold.map(PurchaseWireMoney.init)
        payPerHour = value.settings.payPerHour.map(PurchaseWireMoney.init)
        payJob = value.settings.payJob?.rawValue
        waitTiers = value.settings.waitTiers.rows.map { .init(from: $0.from.canonicalString, days: $0.days) }
        revision = value.revision.rawValue
    }

    /// The whole book. Each wait, review, commitment, challenge, and draft has one identity, and one record is the
    /// purchase of one wait: two stored reviews of a record would hold two return dates, and neither is the date.
    func value() throws -> NativePurchaseBook {
        _ = try purchaseUnique(waits.map(\.id))
        _ = try purchaseUnique(waits.compactMap(\.boughtEvent))
        _ = try purchaseUnique(reviews.map(\.event))
        _ = try purchaseUnique(commitments.map(\.id))
        _ = try purchaseUnique(challenges.map(\.id))
        _ = try purchaseUnique(captures.map(\.id))
        return try .init(
            waits: waits.map { try $0.value() }, reviews: reviews.map { try $0.value() },
            commitments: commitments.map { try $0.value() }, challenges: challenges.map { try $0.value() },
            captures: captures.map { try $0.value() },
            settings: .init(
                reviewCategories: purchaseUnique(reviewCategories.map { .init($0) }),
                smallPurchaseThreshold: try smallThreshold?.value(), payPerHour: try payPerHour?.value(),
                waitTiers: try NativeWaitTiers(
                    rows: waitTiers.map { try .init(from: ExactDecimal($0.from), days: $0.days) }),
                payJob: payJob.map { .init($0) }),
            revision: Revision(revision))
    }
}

/// One wait tier: the price where it starts, as an exact decimal string, and its days.
struct PurchaseWireTier: Codable, Equatable {
    let from: String
    let days: Int
}
