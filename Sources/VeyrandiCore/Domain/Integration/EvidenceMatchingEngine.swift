import Foundation

public enum EvidenceMatchingEngine {
    public static func candidates(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        records: EvidenceMatchingRecords, maximumCandidates: Int = 10000
    ) throws -> FinancialCalculationResult<EvidenceMatchingResult> {
        try context.requireCurrent(current)
        guard records.evidence.count <= 4096, (1...100000).contains(maximumCandidates) else {
            throw DomainValidationError.outOfRange("evidence matching limit")
        }
        try validate(records, spaceID: context.basis.spaceID)
        let effective = records.evidence.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        let groups = group(effective)
        let active = effective.filter { ![.removed, .reversed].contains($0.observation.status) }
        let keys = Dictionary(uniqueKeysWithValues: records.evidence.map { ($0.id, reviewKey($0)) })
        let corrected = Set(records.correctionLinks.compactMap { keys[$0.evidence.id] })
        let separated = decidedPairs(records.decisions, keys: keys)
        let candidates = try scan(
            active, records: records, spaceID: context.basis.spaceID,
            review: ReviewState(keys: keys, corrected: corrected, separated: separated),
            maximumCandidates: maximumCandidates)
        let unlisted = active.filter { fingerprint($0) == nil }
            .map { ScopedReference<SourceEvidence>(spaceID: context.basis.spaceID, id: $0.id) }
        let capture = try context.capturing(
            records.evidence.map {
                try FinancialInputCapture.record(
                    ScopedReference<SourceEvidence>(spaceID: context.basis.spaceID, id: $0.id),
                    metadata: $0.metadata)
            }
                + records.accountBindings.map {
                    FinancialInputCapture.record($0.id, metadata: $0.metadata)
                })
        return try .init(
            context: capture, formula: "evidence.candidates",
            value: EvidenceMatchingResult(
                records: records, identityGroups: groups, candidates: candidates, notFingerprintable: unlisted))
    }

    /// A review key is the stable identity of an observation, else its own id.
    /// A decision keyed this way survives a provider refresh.
    private enum ReviewKey: Hashable {
        case identity(EvidenceStableIdentity)
        case evidence(EntityID<SourceEvidence>)
    }

    private static func reviewKey(_ evidence: SourceEvidence) -> ReviewKey {
        evidence.externalIdentity.map { .identity(EvidenceStableIdentity($0)) } ?? .evidence(evidence.id)
    }

    /// Unordered pairs of review keys that one decision names together.
    private static func decidedPairs(
        _ decisions: [MatchDecision], keys: [EntityID<SourceEvidence>: ReviewKey]
    ) -> Set<Set<ReviewKey>> {
        var pairs: Set<Set<ReviewKey>> = []
        for decision in decisions {
            let members = Array(Set(decision.evidence.compactMap { keys[$0.id] }))
            for (index, first) in members.enumerated() {
                for second in members.dropFirst(index + 1) { pairs.insert([first, second]) }
            }
        }
        return pairs
    }

    private struct ReviewState {
        let keys: [EntityID<SourceEvidence>: ReviewKey]
        let corrected: Set<ReviewKey>
        let separated: Set<Set<ReviewKey>>
    }

    /// Pairs come from the identity and fingerprint buckets, in the order of the sorted evidence.
    private static func scan(
        _ active: [SourceEvidence], records: EvidenceMatchingRecords, spaceID: SpaceID,
        review: ReviewState, maximumCandidates: Int
    ) throws -> [EvidenceMatchCandidate] {
        var byIdentity: [EvidenceStableIdentity: [Int]] = [:]
        var byFingerprint: [EvidenceFingerprint: [Int]] = [:]
        for (index, item) in active.enumerated() {
            if let identity = item.externalIdentity {
                byIdentity[EvidenceStableIdentity(identity), default: []].append(index)
            }
            if let fingerprint = fingerprint(item) { byFingerprint[fingerprint, default: []].append(index) }
        }
        var candidates: [EvidenceMatchCandidate] = []
        for (index, first) in active.enumerated() {
            var partners: Set<Int> = []
            if let identity = first.externalIdentity {
                partners.formUnion(byIdentity[EvidenceStableIdentity(identity), default: []].filter { $0 > index })
            }
            if let fingerprint = fingerprint(first) {
                partners.formUnion(byFingerprint[fingerprint, default: []].filter { $0 > index })
            }
            for partner in partners.sorted() {
                let second = active[partner]
                guard let left = review.keys[first.id], let right = review.keys[second.id],
                    !review.corrected.contains(left), !review.corrected.contains(right),
                    !review.separated.contains([left, right])
                else { continue }
                guard candidates.count < maximumCandidates else {
                    throw DomainValidationError.outOfRange("evidence candidate count")
                }
                candidates.append(
                    EvidenceMatchCandidate(
                        first: .init(spaceID: spaceID, id: first.id),
                        second: .init(spaceID: spaceID, id: second.id),
                        basis: candidateBasis(first, second, merchants: records.merchantLabels)))
            }
        }
        return candidates
    }

    private static func group(_ evidence: [SourceEvidence]) -> [EvidenceIdentityGroup] {
        var groups: [EvidenceStableIdentity: [SourceEvidence]] = [:]
        for item in evidence {
            if let identity = item.externalIdentity {
                groups[EvidenceStableIdentity(identity), default: []].append(item)
            }
        }
        return groups.map { identity, observations in
            EvidenceIdentityGroup(
                identity: identity, observations: observations.sorted(by: observedBefore),
                requiresReview: Set(observations.compactMap { $0.observation.amount }).count > 1
                    || Set(observations.compactMap { $0.observation.dates?.financialDate }).count > 1)
        }.sorted {
            identityOrder($0.identity).lexicographicallyPrecedes(identityOrder($1.identity))
        }
    }

    /// Orders observations by instant, then external revision (nil first), then id, so the latest comes last.
    private static func observedBefore(_ first: SourceEvidence, _ second: SourceEvidence) -> Bool {
        let left = (first.observation.observedAt, first.externalIdentity?.externalRevision ?? "")
        let right = (second.observation.observedAt, second.externalIdentity?.externalRevision ?? "")
        if left.0 != right.0 { return left.0 < right.0 }
        if left.1 != right.1 { return left.1 < right.1 }
        return first.id.rawValue.uuidString < second.id.rawValue.uuidString
    }

    private static func identityOrder(_ identity: EvidenceStableIdentity) -> [String] {
        [identity.sourceID, identity.sourceAccountID, identity.externalID]
    }

    /// Called only for a pair that shares a stable identity or a fingerprint.
    private static func candidateBasis(
        _ first: SourceEvidence, _ second: SourceEvidence, merchants: [EntityID<SourceEvidence>: String]
    ) -> EvidenceCandidateBasis {
        if let left = first.externalIdentity, let right = second.externalIdentity {
            if EvidenceStableIdentity(left) == EvidenceStableIdentity(right) { return .stableIdentity }
        }
        guard let merchant = normalizedMerchant(merchants[first.id]),
            merchant == normalizedMerchant(merchants[second.id])
        else { return .amountAndDate }
        return .amountDateAndMerchant
    }

    private static func fingerprint(_ evidence: SourceEvidence) -> EvidenceFingerprint? {
        guard let amount = evidence.observation.amount, !amount.isZero,
            let date = evidence.observation.dates?.financialDate
        else { return nil }
        return EvidenceFingerprint(amount: amount, date: date)
    }

    private static func normalizedMerchant(_ label: String?) -> String? {
        let folded = label?.split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
        return folded?.isEmpty == false ? folded : nil
    }

    private static func validate(_ records: EvidenceMatchingRecords, spaceID: SpaceID) throws {
        try PlanningValidation.unique(records.evidence.map(\.id))
        let ids = Set(records.evidence.map(\.id))
        guard Set(records.merchantLabels.keys).isSubset(of: ids) else {
            throw DomainValidationError.missingReference("evidence merchant")
        }
        for item in records.evidence {
            try item.metadata.require(spaceID: spaceID)
            try IntegrationValidation.requireFinite(item.observation.observedAt, field: "evidence observation")
        }
        for decision in records.decisions {
            try IntegrationValidation.requireFinite(decision.reviewedAt, field: "evidence decision")
            try PlanningValidation.name(decision.basis)
            for reference in decision.evidence {
                try reference.require(spaceID: spaceID)
                guard ids.contains(reference.id) else {
                    throw DomainValidationError.missingReference("decision evidence")
                }
            }
        }
        try requireConsistent(records.decisions)
        try PlanningValidation.unique(records.accountBindings.map(\.id))
        for binding in records.accountBindings { try binding.metadata.require(spaceID: spaceID) }
        try ExternalAccountBinding.requireUnique(records.accountBindings)
        for link in records.correctionLinks {
            try link.evidence.require(spaceID: spaceID)
            guard link.target.spaceID == spaceID, ids.contains(link.evidence.id), link.relation == .correction else {
                throw DomainValidationError.invalidValue("evidence correction link")
            }
        }
    }
}

extension EvidenceMatchingEngine {
    /// A separate decision names a pair; one evidence item has one event; no pair is both separated and matched.
    fileprivate static func requireConsistent(_ decisions: [MatchDecision]) throws {
        var events: [EntityID<SourceEvidence>: ScopedReference<LedgerEvent>] = [:]
        var matchedPairs: Set<Set<EntityID<SourceEvidence>>> = []
        var separatedPairs: Set<Set<EntityID<SourceEvidence>>> = []
        for decision in decisions {
            let members = decision.evidence.map(\.id).sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
            switch decision.outcome {
            case .separate:
                guard members.count >= 2 else {
                    throw DomainValidationError.invalidValue("evidence separate decision")
                }
            case .matched(let event):
                for member in members {
                    guard events.updateValue(event, forKey: member).map({ $0 == event }) ?? true else {
                        throw DomainValidationError.conflict
                    }
                }
            }
            for (index, first) in members.enumerated() {
                for second in members.dropFirst(index + 1) {
                    if case .separate = decision.outcome {
                        separatedPairs.insert([first, second])
                    } else {
                        matchedPairs.insert([first, second])
                    }
                }
            }
        }
        guard separatedPairs.isDisjoint(with: matchedPairs) else { throw DomainValidationError.conflict }
    }
}
