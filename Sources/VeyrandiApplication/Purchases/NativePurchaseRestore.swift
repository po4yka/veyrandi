public import VeyrandiCore

extension NativePurchaseBook {
    /// The book of a restored space. Each reference to a record, a category, a payee, a tag, or a goal allocation
    /// moves to its restored identity; a reference that the restore did not keep is dropped, so it never attaches to an
    /// unrelated record. Pending Wallet drafts stay pending.
    public func restoring(from source: SpaceID, using restored: LedgerRestoredBook) throws -> Self {
        guard restored.book.spaceID != source else { throw DomainValidationError.scopeMismatch }
        let map = NativePurchaseRestoreMap(source: source, restored: restored)
        let waits = try self.waits.map { try map.wait($0) }
        let reviews = self.reviews.compactMap { review -> NativePurchaseReview? in
            guard let event = map.id(review.event) else { return nil }
            return .init(
                event: event, answer: review.answer, reason: review.reason, answeredOn: review.answeredOn,
                returnBy: review.returnBy, refunded: review.refunded, refunds: review.refunds.compactMap { map.id($0) })
        }
        let commitments = self.commitments.compactMap { map.commitment($0) }
        let challenges = try self.challenges.compactMap { try map.challenge($0) }
        let captures = self.captures.compactMap { map.capture($0) }
        var settings = self.settings
        settings.reviewCategories = Set(settings.reviewCategories.compactMap { map.id($0) })
        return .init(
            waits: waits, reviews: reviews, commitments: commitments, challenges: challenges, captures: captures,
            settings: settings)
    }
}

struct NativePurchaseRestoreMap {
    let source: SpaceID
    let restored: LedgerRestoredBook

    func id<Entity: DomainEntity>(_ value: EntityID<Entity>) -> EntityID<Entity>? {
        let reference = ScopedReference<Entity>(spaceID: source, id: value)
        guard restored.identityBindings[EntityPointer(reference)] != nil else { return nil }
        return try? restored.reference(for: reference).id
    }

    func wait(_ value: NativePurchaseWait) throws -> NativePurchaseWait {
        var start = try NativePurchaseWait(
            id: value.id, plan: value.plan, name: value.name, price: value.price,
            category: value.category.flatMap { id($0) },
            payee: value.payee, startedAt: value.startedAt, tierDays: value.tierDays,
            timeZoneIdentifier: value.timeZoneIdentifier, desireAtStart: value.desireAtStart, note: value.note,
            endsAt: value.endsAt)
        start.parts = value.parts
        start.reasons = value.reasons
        start.decisionReasons = value.decisionReasons
        start.rejected = Set(value.rejected.compactMap { id($0) })
        start.movedToGoal = value.movedToGoal.flatMap { moved in
            id(moved.allocation).map { NativeMovedToGoal(allocation: $0, amount: moved.amount) }
        }
        let outcome: NativeWaitOutcome? =
            if case .bought(let event) = value.outcome {
                .bought(event: event.flatMap { id($0) })
            } else {
                value.outcome
            }
        return try .restored(
            start, endsAt: value.endsAt, outcome: outcome, decidedAt: value.decidedAt,
            desireAtDecision: value.desireAtDecision)
    }

    func commitment(_ value: NativeSpendingCommitment) -> NativeSpendingCommitment? {
        func rule(_ rule: NativeCommitmentRule) -> NativeCommitmentRule? {
            switch rule {
            case .waitAtOrAbove: return rule
            case .cap(let category, let period, let limit):
                return id(category).map { .cap(category: $0, period: period, limit: limit) }
            }
        }
        guard let current = rule(value.rule) else { return nil }
        // A pending change whose category was not restored is dropped, so it never turns into a delete.
        let pending = value.pending.flatMap { change -> NativeCommitmentChange? in
            let mapped = change.rule.flatMap(rule)
            guard change.rule == nil || mapped != nil else { return nil }
            return NativeCommitmentChange(rule: mapped, paused: change.paused, effectiveAt: change.effectiveAt)
        }
        return .init(id: value.id, rule: current, paused: value.paused, pending: pending)
    }

    func challenge(_ value: NativeSpendingChallenge) throws -> NativeSpendingChallenge? {
        let categories = Set(value.categories.compactMap { id($0) })
        let payees = Set(value.payees.compactMap { id($0) })
        let tags = Set(value.tags.compactMap { id($0) })
        guard !categories.isEmpty || !payees.isEmpty || !tags.isEmpty else { return nil }
        return try .init(
            id: value.id, name: value.name, period: value.period, categories: categories, payees: payees, tags: tags,
            allowance: value.allowance)
    }

    func capture(_ value: NativeWalletCapture) -> NativeWalletCapture? {
        var copy = value
        if case .confirmed(let event) = value.state {
            guard let mapped = id(event) else { return nil }
            copy.state = .confirmed(mapped)
        }
        return copy
    }
}
