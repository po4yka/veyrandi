public import Foundation
public import VeyrandiCore

/// How a wait ended. A bought wait can name the confirmed expense; a skip keeps its last price as an estimate.
public enum NativeWaitOutcome: Hashable, Sendable {
    case bought(event: EntityID<LedgerEvent>?)
    case skipped
    case removed
}

public enum NativeWaitStatus: Hashable, Sendable { case waiting, readyToDecide, decided }

/// A wait before a purchase (F-261). The tier and the end are fixed at the start; a later price edit does not
/// shorten the wait, and only an extension moves the end.
/// A reason chip of a wait (F-261). The words are neutral; none is a judgment.
public enum NativeWaitReason: String, CaseIterable, Hashable, Sendable {
    case need, replacement, gift, sale, want
}

public struct NativePurchaseWait: Hashable, Sendable, Identifiable {
    public let id: UUID
    /// The purchase plan of this decision. The life book owns the plan; `NativePurchasePlans.sync` keeps it current.
    public let plan: UUID
    public var name: String
    /// The last price. Variance and a skip estimate use it.
    public var price: Money
    public var category: EntityID<VeyrandiCore.Category>?
    public var payee: String
    public let startedAt: Date
    public private(set) var endsAt: Date
    public let tierDays: Int
    public let timeZoneIdentifier: String
    /// Desire from 1 to 5, at the start and at the decision.
    public var desireAtStart: Int?
    public var desireAtDecision: Int?
    public var note: String
    /// Optional reason chips at the start of the wait and at the decision. They never block a decision.
    public var reasons: Set<NativeWaitReason> = []
    public var decisionReasons: Set<NativeWaitReason> = []
    /// Stated terms when the purchase is paid in parts; nil for a single payment.
    public var parts: NativePayInParts?
    /// The goal funding that a skipped purchase moved, with its amount. It is funding, not an estimate.
    public var movedToGoal: NativeMovedToGoal?
    /// Records that the person answered "Not this" for. They are not offered again for this wait.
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
        // A saved wait keeps its saved end. A new calculation can differ after a change of time zone data, and the
        // end of a wait never moves by itself.
        if let stored {
            guard stored >= startedAt else { throw DomainValidationError.invalidValue("purchase wait end") }
            endsAt = stored
        } else {
            endsAt = try NativeWaitTiers.end(of: startedAt, days: tierDays, timeZoneIdentifier: timeZoneIdentifier)
        }
    }

    /// A stored wait with its saved end and decision. The end is the saved one and is not calculated again.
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

    /// True when the decision came before the end of the wait.
    public var decidedEarly: Bool { decidedAt.map { $0 < endsAt } ?? false }

    /// Moves the end later by whole days at the same local time.
    public mutating func extend(days: Int) throws {
        guard outcome == nil, (1...365).contains(days) else {
            throw DomainValidationError.invalidState("wait extension")
        }
        endsAt = try NativeWaitTiers.end(of: endsAt, days: days, timeZoneIdentifier: timeZoneIdentifier)
    }

    /// The whole days until the end, rounded up; zero once the wait has ended. A day is a calendar day in the zone
    /// of the wait, so a clock change inside the wait adds no day.
    public func daysLeft(at now: Date) -> Int {
        guard now < endsAt else { return 0 }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .gmt
        let whole = calendar.dateComponents([.day], from: now, to: endsAt).day ?? 0
        let reached = calendar.date(byAdding: .day, value: whole, to: now) ?? endsAt
        return whole + (reached < endsAt ? 1 : 0)
    }

    /// Takes back a skip, a removal, or a purchase without a record. Moved funding or a confirmed record keeps the
    /// decision: those facts live in the ledger, and a reopened wait would hide them.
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
                    // A skip can become a purchase, and a purchase without a record can get its record later.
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

/// The "Worth it?" answer and the return window of one expense record (F-263). An edit keeps them; a refund marks
/// them refunded; a deleted record drops out of every rate.
public struct NativePurchaseReview: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public var answer: NativeWorthAnswer?
    public var reason: String
    public var answeredOn: FinancialDate?
    public var returnBy: FinancialDate?
    /// The person's own mark, for a refund that is not recorded here.
    public var refunded: Bool
    /// Refund records added for this purchase. Their sum never exceeds the purchase.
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

    /// Marked by the person or with at least one recorded refund.
    public var isRefunded: Bool { refunded || !refunds.isEmpty }
}

/// Review settings of the space: the categories whose larger expenses are reviewed, and the small purchase line.
public struct NativePurchaseSettings: Hashable, Sendable {
    public var reviewCategories: Set<EntityID<VeyrandiCore.Category>>
    /// The amount below which a purchase counts as small, per currency; nil hides the line.
    public var smallPurchaseThreshold: Money?
    /// Net pay for one hour of work, the basis of the work-hours line of a purchase check.
    public var payPerHour: Money?
    /// The wait by price of this space, in the reporting currency.
    public var waitTiers: NativeWaitTiers
    /// The job of the viewing person whose terms give the pay basis; it wins over `payPerHour`.
    public var payJob: EntityID<Job>?

    public init(
        reviewCategories: Set<EntityID<VeyrandiCore.Category>> = [], smallPurchaseThreshold: Money? = nil,
        payPerHour: Money? = nil, waitTiers: NativeWaitTiers = .standard, payJob: EntityID<Job>? = nil
    ) {
        self.payJob = payJob
        self.reviewCategories = reviewCategories
        self.smallPurchaseThreshold = smallPurchaseThreshold
        self.payPerHour = payPerHour
        self.waitTiers = waitTiers
    }
}

/// The purchase decisions of one book. It moves no money; the ledger stays the only source of actuals.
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

    /// The same contents with another revision, for a store that accepts a save.
    public func with(revision: Revision) -> Self {
        .init(
            waits: waits, reviews: reviews, commitments: commitments, challenges: challenges, captures: captures,
            settings: settings, revision: revision)
    }
}

/// Reads and saves the purchase book of one space. A save with a stale revision fails with a conflict.
public protocol NativePurchaseDecisionStore: Sendable {
    func read() async throws -> NativePurchaseBook
    func save(_ book: NativePurchaseBook, expectedRevision: Revision) async throws -> NativePurchaseBook
}
