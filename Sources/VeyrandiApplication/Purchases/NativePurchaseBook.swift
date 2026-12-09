public import Foundation
public import VeyrandiCore

public enum NativeWaitOutcome: Hashable, Sendable {
    case bought(event: EntityID<LedgerEvent>?)
    case skipped
    case removed
}

public enum NativeWaitStatus: Hashable, Sendable { case waiting, readyToDecide, decided }

public enum NativeWaitReason: String, CaseIterable, Hashable, Sendable {
    case need, replacement, gift, sale, want
}

public struct NativePurchaseWait: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let plan: UUID
    public var name: String
    public var price: Money
    public var category: EntityID<VeyrandiCore.Category>?
    public var payee: String
    public let startedAt: Date
    public private(set) var endsAt: Date
    public let tierDays: Int
    public let timeZoneIdentifier: String
    public var desireAtStart: Int?
    public var desireAtDecision: Int?
    public var note: String
    public var reasons: Set<NativeWaitReason> = []
    public var decisionReasons: Set<NativeWaitReason> = []
    public var parts: NativePayInParts?
    public var movedToGoal: NativeMovedToGoal?
    public var rejected: Set<EntityID<LedgerEvent>> = []
    public private(set) var outcome: NativeWaitOutcome?
    public private(set) var decidedAt: Date?

    public init(
        id: UUID = UUID(), plan: UUID = UUID(), name: String, price: Money,
        category: EntityID<VeyrandiCore.Category>? = nil,
        payee: String = "", startedAt: Date, tierDays: Int, timeZoneIdentifier: String, desireAtStart: Int? = nil,
        note: String = "", endsAt stored: Date? = nil
    ) throws {
        guard DomainText.label(name, maximumLength: 120) != nil, (0...365).contains(tierDays),
            desireAtStart.map({ (1...5).contains($0) }) ?? true
        else { throw DomainValidationError.invalidValue("purchase wait") }
        try price.requirePositive()
        self.id = id
        self.plan = plan
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.price = price
        self.category = category
        self.payee = payee
        self.startedAt = startedAt
        self.tierDays = tierDays
        self.timeZoneIdentifier = timeZoneIdentifier
        self.desireAtStart = desireAtStart
        self.note = note
        if let stored {
            guard stored >= startedAt else { throw DomainValidationError.invalidValue("purchase wait end") }
            endsAt = stored
        } else {
            endsAt = try NativeWaitTiers.end(of: startedAt, days: tierDays, timeZoneIdentifier: timeZoneIdentifier)
        }
    }

    public static func restored(
        _ start: Self, endsAt: Date, outcome: NativeWaitOutcome?, decidedAt: Date?, desireAtDecision: Int?
    ) throws -> Self {
        guard endsAt >= start.startedAt, (outcome == nil) == (decidedAt == nil),
            desireAtDecision.map({ (1...5).contains($0) }) ?? true
        else {
            throw DomainValidationError.invalidValue("stored purchase wait")
        }
        var value = start
        value.endsAt = endsAt
        value.outcome = outcome
        value.decidedAt = decidedAt
        value.desireAtDecision = desireAtDecision
        return value
    }

    public func status(at now: Date) -> NativeWaitStatus {
        if outcome != nil { return .decided }
        return now >= endsAt ? .readyToDecide : .waiting
    }

    public var decidedEarly: Bool { decidedAt.map { $0 < endsAt } ?? false }

    public mutating func extend(days: Int) throws {
        guard outcome == nil, (1...365).contains(days) else {
            throw DomainValidationError.invalidState("wait extension")
        }
        endsAt = try NativeWaitTiers.end(of: endsAt, days: days, timeZoneIdentifier: timeZoneIdentifier)
    }

    public func daysLeft(at now: Date) -> Int {
        guard now < endsAt else { return 0 }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .gmt
        let whole = calendar.dateComponents([.day], from: now, to: endsAt).day ?? 0
        let reached = calendar.date(byAdding: .day, value: whole, to: now) ?? endsAt
        return whole + (reached < endsAt ? 1 : 0)
    }

    public mutating func reopen() throws {
        guard movedToGoal == nil else { throw DomainValidationError.invalidState("wait reopen") }
        switch outcome {
        case .skipped, .removed, .bought(event: nil): break
        case .bought, nil: throw DomainValidationError.invalidState("wait reopen")
        }
        outcome = nil
        decidedAt = nil
    }

    public mutating func decide(_ outcome: NativeWaitOutcome, desire: Int?, at instant: Date) throws {
        guard
            self.outcome == nil
                || {
                    if case .skipped = self.outcome, case .bought = outcome { return true }
                    if case .bought(nil) = self.outcome, case .bought(.some) = outcome { return true }
                    return false
                }(), desire.map({ (1...5).contains($0) }) ?? true
        else { throw DomainValidationError.invalidState("wait decision") }
        self.outcome = outcome
        desireAtDecision = desire ?? desireAtDecision
        decidedAt = instant
    }
}

public enum NativeWorthAnswer: String, Hashable, Sendable, CaseIterable { case worthIt, notSure, notWorthIt }

public struct NativePurchaseReview: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public var answer: NativeWorthAnswer?
    public var reason: String
    public var answeredOn: FinancialDate?
    public var returnBy: FinancialDate?
    public var refunded: Bool
    public var refunds: [EntityID<LedgerEvent>]

    public init(
        event: EntityID<LedgerEvent>, answer: NativeWorthAnswer? = nil, reason: String = "",
        answeredOn: FinancialDate? = nil, returnBy: FinancialDate? = nil, refunded: Bool = false,
        refunds: [EntityID<LedgerEvent>] = []
    ) {
        self.event = event
        self.answer = answer
        self.reason = reason
        self.answeredOn = answeredOn
        self.returnBy = returnBy
        self.refunded = refunded
        self.refunds = refunds
    }

    public var isRefunded: Bool { refunded || !refunds.isEmpty }
}

public struct NativePurchaseSettings: Hashable, Sendable {
    public var reviewCategories: Set<EntityID<VeyrandiCore.Category>>
    public var smallPurchaseThreshold: Money?
    public var payPerHour: Money?
    public var waitTiers: NativeWaitTiers
    public var payJob: EntityID<Job>?
    public var independence: NativeIndependenceInputs?

    public init(
        reviewCategories: Set<EntityID<VeyrandiCore.Category>> = [], smallPurchaseThreshold: Money? = nil,
        payPerHour: Money? = nil, waitTiers: NativeWaitTiers = .standard, payJob: EntityID<Job>? = nil,
        independence: NativeIndependenceInputs? = nil
    ) {
        self.payJob = payJob
        self.independence = independence
        self.reviewCategories = reviewCategories
        self.smallPurchaseThreshold = smallPurchaseThreshold
        self.payPerHour = payPerHour
        self.waitTiers = waitTiers
    }
}

public struct NativePurchaseBook: Hashable, Sendable {
    public var waits: [NativePurchaseWait]
    public var reviews: [NativePurchaseReview]
    public var commitments: [NativeSpendingCommitment]
    public var challenges: [NativeSpendingChallenge]
    public var captures: [NativeWalletCapture]
    public var settings: NativePurchaseSettings
    public let revision: Revision

    public init(
        waits: [NativePurchaseWait] = [], reviews: [NativePurchaseReview] = [],
        commitments: [NativeSpendingCommitment] = [], challenges: [NativeSpendingChallenge] = [],
        captures: [NativeWalletCapture] = [], settings: NativePurchaseSettings = .init(), revision: Revision = .initial
    ) {
        self.waits = waits
        self.reviews = reviews
        self.commitments = commitments
        self.challenges = challenges
        self.captures = captures
        self.settings = settings
        self.revision = revision
    }

    public func review(for event: EntityID<LedgerEvent>) -> NativePurchaseReview {
        reviews.first { $0.event == event } ?? .init(event: event)
    }

    public mutating func update(_ review: NativePurchaseReview) {
        reviews.removeAll { $0.event == review.event }
        reviews.append(review)
    }

    public func with(revision: Revision) -> Self {
        .init(
            waits: waits, reviews: reviews, commitments: commitments, challenges: challenges, captures: captures,
            settings: settings, revision: revision)
    }
}

public protocol NativePurchaseDecisionStore: Sendable {
    func read() async throws -> NativePurchaseBook
    func save(_ book: NativePurchaseBook, expectedRevision: Revision) async throws -> NativePurchaseBook
}

extension NativeLifeTime {
    public init?(settings: NativePurchaseSettings, jobs: [NativeJob], rates: [ExchangeRateBasis]?) {
        if let id = settings.payJob, let job = jobs.first(where: { $0.id == id && !$0.archived }) {
            basis = .job(
                job.terms.map {
                    LifeTimePayTerms(starts: $0.starts, definition: $0.definition, referenceHours: $0.referenceHours)
                })
        } else if let rate = settings.payPerHour {
            basis = .rate(rate)
        } else {
            return nil
        }
        self.rates = rates ?? []
    }
}
