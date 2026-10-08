import Foundation
import Testing
import VeyrandiCore

struct EvidenceMatchingTests {
    @Test func explicitSeparateDecisionSuppressesFingerprintSuggestion() throws {
        let fixture = try AnalyticsFixture()
        let metadata = try RecordMetadata(
            spaceID: fixture.context.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let observation = try EvidenceObservation(
            status: .pending, amount: fixture.money("10"),
            dates: EvidenceDateRoles(financialDate: fixture.day), observedAt: metadata.createdAt,
            provenance: "synthetic")
        let first = try SourceEvidence(
            metadata: metadata, kind: .bank,
            externalIdentity: try ExternalEvidenceIdentity(
                sourceID: "bank", sourceAccountID: "card", externalID: "1"), observation: observation)
        let second = try SourceEvidence(
            metadata: metadata, kind: .bank,
            externalIdentity: try ExternalEvidenceIdentity(
                sourceID: "bank", sourceAccountID: "card", externalID: "2"), observation: observation)
        let decision = try MatchDecision(
            evidence: [
                .init(spaceID: metadata.spaceID, id: first.id),
                .init(spaceID: metadata.spaceID, id: second.id),
            ], outcome: .separate, basis: "reviewed", reviewedAt: metadata.createdAt)
        let result = try EvidenceMatchingEngine.candidates(
            context: fixture.context, current: fixture.context.basis,
            records: EvidenceMatchingRecords(evidence: [first, second], decisions: [decision]))
        #expect(result.value?.candidates.isEmpty == true)
        #expect(result.value?.records.decisions == [decision])
    }
    func observation(
        _ fixture: AnalyticsFixture, externalID: String,
        state: LifecycleState = .active, revision: Revision = .initial
    ) throws -> SourceEvidence {
        let metadata = try RecordMetadata.fixture(
            spaceID: fixture.context.basis.spaceID, revision: revision,
            createdAt: Date(timeIntervalSince1970: 0), state: state)
        return try SourceEvidence(
            metadata: metadata, kind: .bank,
            externalIdentity: ExternalEvidenceIdentity(
                sourceID: "bank", sourceAccountID: "card", externalID: externalID),
            observation: EvidenceObservation(
                status: .pending, amount: fixture.money("10"), dates: EvidenceDateRoles(financialDate: fixture.day),
                observedAt: metadata.createdAt, provenance: "synthetic"))
    }

    func evidence(
        _ fixture: AnalyticsFixture, id: String? = nil, externalID: String?, status: EvidenceStatus = .pending,
        amount: String? = "10", date: FinancialDate? = nil, observedAt: TimeInterval = 0,
        externalRevision: String? = nil
    ) throws -> SourceEvidence {
        let metadata = try RecordMetadata(
            spaceID: fixture.context.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        return try SourceEvidence(
            id: id.map { EntityID(try #require(UUID(uuidString: $0))) } ?? EntityID(), metadata: metadata,
            kind: .bank,
            externalIdentity: externalID.map {
                try ExternalEvidenceIdentity(
                    sourceID: "bank", sourceAccountID: "card", externalID: $0, externalRevision: externalRevision)
            },
            observation: EvidenceObservation(
                status: status, amount: amount.map { try fixture.money($0) },
                dates: EvidenceDateRoles(financialDate: date ?? fixture.day),
                observedAt: Date(timeIntervalSince1970: observedAt), provenance: "synthetic"))
    }

    func run(
        _ fixture: AnalyticsFixture, _ records: EvidenceMatchingRecords
    ) throws -> EvidenceMatchingResult {
        let result = try EvidenceMatchingEngine.candidates(
            context: fixture.context, current: fixture.context.basis, records: records)
        return try #require(result.value)
    }

    @Test func removedAndReversedObservationsFormNoCandidateButStayInGroups() throws {
        let fixture = try AnalyticsFixture()
        for status in [EvidenceStatus.removed, .reversed] {
            let live = try evidence(fixture, externalID: "live")
            let gone = try evidence(fixture, externalID: "gone", status: status)
            let result = try run(fixture, EvidenceMatchingRecords(evidence: [live, gone]))
            #expect(result.candidates.isEmpty)
            let sameLive = try evidence(fixture, externalID: "same")
            let sameGone = try evidence(fixture, externalID: "same", status: status, observedAt: 1)
            let grouped = try run(fixture, EvidenceMatchingRecords(evidence: [sameLive, sameGone]))
            #expect(grouped.candidates.isEmpty)
            #expect(grouped.identityGroups.count == 1)
            #expect(Set(grouped.identityGroups[0].observations.map(\.id)) == [sameLive.id, sameGone.id])
        }
    }

    @Test func groupObservationsFollowInstantThenRevisionThenId() throws {
        let fixture = try AnalyticsFixture()
        let zero = "00000000-0000-0000-0000-00000000000"
        let latest = try evidence(fixture, id: zero + "1", externalID: "one", observedAt: 30)
        let early = try evidence(fixture, id: zero + "2", externalID: "one", observedAt: 10, externalRevision: "r1")
        let tieHigh = try evidence(fixture, id: zero + "4", externalID: "one", observedAt: 10, externalRevision: "r2")
        let tieLow = try evidence(fixture, id: zero + "3", externalID: "one", observedAt: 10, externalRevision: "r2")
        let result = try run(fixture, EvidenceMatchingRecords(evidence: [latest, early, tieHigh, tieLow]))
        let order = result.identityGroups[0].observations.map(\.id)
        #expect(order == [early.id, tieLow.id, tieHigh.id, latest.id])
    }

    func reference(_ fixture: AnalyticsFixture, _ item: SourceEvidence) -> ScopedReference<SourceEvidence> {
        .init(spaceID: fixture.context.basis.spaceID, id: item.id)
    }

    func pairs(_ result: EvidenceMatchingResult) -> Set<Set<EntityID<SourceEvidence>>> {
        Set(result.candidates.map { [$0.first.id, $0.second.id] })
    }

    func decision(
        _ fixture: AnalyticsFixture, _ items: [SourceEvidence], outcome: MatchOutcome = .separate
    ) throws -> MatchDecision {
        try MatchDecision(
            evidence: Set(items.map { reference(fixture, $0) }), outcome: outcome, basis: "reviewed",
            reviewedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func decisionSuppressesOnlyItsOwnPair() throws {
        let fixture = try AnalyticsFixture()
        let first = try evidence(fixture, externalID: nil)
        let second = try evidence(fixture, externalID: nil)
        let third = try evidence(fixture, externalID: nil)
        let separate = try decision(fixture, [first, second])
        let result = try run(
            fixture, EvidenceMatchingRecords(evidence: [first, second, third], decisions: [separate]))
        #expect(pairs(result) == [[first.id, third.id], [second.id, third.id]])

        let fourth = try evidence(fixture, externalID: nil)
        let event = ScopedReference<LedgerEvent>(spaceID: fixture.context.basis.spaceID, id: .init())
        let matched = try decision(fixture, [first, second, third], outcome: .matched(event))
        let triple = try run(
            fixture, EvidenceMatchingRecords(evidence: [first, second, third, fourth], decisions: [matched]))
        #expect(pairs(triple) == [[first.id, fourth.id], [second.id, fourth.id], [third.id, fourth.id]])
    }

    @Test func decisionsFollowStableIdentityAcrossProviderRefreshes() throws {
        let fixture = try AnalyticsFixture()
        let first = try evidence(fixture, externalID: "a")
        let second = try evidence(fixture, externalID: "b")
        let refreshed = try evidence(fixture, externalID: "a", observedAt: 5, externalRevision: "r2")
        let separate = try decision(fixture, [first, second])
        let result = try run(
            fixture, EvidenceMatchingRecords(evidence: [first, second, refreshed], decisions: [separate]))
        #expect(pairs(result) == [[first.id, refreshed.id]])

        let correction = try EvidenceLink(
            evidence: reference(fixture, first),
            target: .event(.init(spaceID: fixture.context.basis.spaceID, id: .init())), relation: .correction)
        let corrected = try run(
            fixture, EvidenceMatchingRecords(evidence: [first, second, refreshed], correctionLinks: [correction]))
        #expect(corrected.candidates.isEmpty)
    }

    @Test func merchantLabelsChooseTheBasisAndNeverRemoveACandidate() throws {
        let fixture = try AnalyticsFixture()
        let first = try evidence(fixture, externalID: nil)
        let second = try evidence(fixture, externalID: nil)
        let cases: [(String?, String?, EvidenceCandidateBasis)] = [
            ("Cafe Roma", nil, .amountAndDate),
            ("Cafe Roma", "Bakery", .amountAndDate),
            (" Cafe   Roma", "cafe roma ", .amountDateAndMerchant),
            (nil, nil, .amountAndDate),
            ("  ", "  ", .amountAndDate),
        ]
        for (left, right, basis) in cases {
            var labels: [EntityID<SourceEvidence>: String] = [:]
            if let left { labels[first.id] = left }
            if let right { labels[second.id] = right }
            let result = try run(fixture, EvidenceMatchingRecords(evidence: [first, second], merchantLabels: labels))
            #expect(
                result.candidates.map(\.basis) == [basis], "\(String(describing: left)) / \(String(describing: right))")
        }
    }

    @Test func largeEvidenceSetFindsTheOnePairQuickly() throws {
        let fixture = try AnalyticsFixture()
        var items = try (1...4094).map { try evidence(fixture, externalID: nil, amount: String($0)) }
        let left = try evidence(fixture, externalID: nil, amount: "9000")
        let right = try evidence(fixture, externalID: nil, amount: "9000")
        items += [left, right]
        let clock = ContinuousClock()
        var result: EvidenceMatchingResult?
        let elapsed = try clock.measure { result = try run(fixture, EvidenceMatchingRecords(evidence: items)) }
        #expect(items.count == 4096)
        #expect(result.map(pairs) == [[left.id, right.id]])
        #expect(elapsed < .seconds(5), "took \(elapsed)")
    }

    @Test func identityGroupFlagsChangedAmountOrFinancialDate() throws {
        let fixture = try AnalyticsFixture()
        let later = try fixture.day.adding(days: 1)
        func flag(_ items: [SourceEvidence], decisions: [MatchDecision] = []) throws -> Bool {
            try run(fixture, EvidenceMatchingRecords(evidence: items, decisions: decisions))
                .identityGroups[0].requiresReview
        }
        let base = try evidence(fixture, externalID: "one")
        let sameAgain = try evidence(fixture, externalID: "one", observedAt: 1)
        let otherDate = try evidence(fixture, externalID: "one", date: later, observedAt: 1)
        let otherAmount = try evidence(fixture, externalID: "one", amount: "11", observedAt: 1)
        #expect(try flag([base, sameAgain]) == false)
        #expect(try flag([base, otherDate]) == true)
        #expect(try flag([base, otherAmount]) == true)
        let reviewed = try decision(fixture, [base, otherDate])
        #expect(try flag([base, otherDate], decisions: [reviewed]) == true)
    }

    @Test func matchingRecordsDefaultToEmptyAndTheResultEchoesThem() throws {
        let fixture = try AnalyticsFixture()
        let empty = EvidenceMatchingRecords(evidence: [])
        #expect(empty.merchantLabels.isEmpty)
        #expect(empty.decisions.isEmpty)
        #expect(empty.correctionLinks.isEmpty)
        let none = try run(fixture, empty)
        #expect(none.records == empty)
        #expect(none.identityGroups.isEmpty)
        #expect(none.candidates.isEmpty)
        #expect(none.notFingerprintable.isEmpty)

        let first = try evidence(fixture, externalID: "one")
        let second = try evidence(fixture, externalID: "two")
        let labels = [first.id: "Cafe Roma"]
        let records = EvidenceMatchingRecords(evidence: [first, second], merchantLabels: labels)
        let result = try run(fixture, records)
        #expect(result.records == records)
        #expect(result.records.merchantLabels == labels)
        #expect(result.candidates.map(\.basis) == [.amountAndDate])
    }

    @Test func evidenceWithoutAFingerprintIsListed() throws {
        let fixture = try AnalyticsFixture()
        let zero = "00000000-0000-0000-0000-00000000000"
        let complete = try evidence(fixture, id: zero + "1", externalID: nil)
        let zeroAmount = try evidence(fixture, id: zero + "3", externalID: nil, amount: "0")
        let noAmount = try evidence(fixture, id: zero + "2", externalID: nil, amount: nil)
        let metadata = try RecordMetadata(
            spaceID: fixture.context.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let noDate = try SourceEvidence(
            id: EntityID(try #require(UUID(uuidString: zero + "4"))), metadata: metadata, kind: .bank,
            observation: EvidenceObservation(
                status: .pending, amount: try fixture.money("10"), observedAt: Date(timeIntervalSince1970: 0),
                provenance: "synthetic"))
        let removed = try evidence(fixture, id: zero + "5", externalID: nil, status: .removed, amount: nil)
        let result = try run(
            fixture, EvidenceMatchingRecords(evidence: [complete, zeroAmount, noAmount, noDate, removed]))
        #expect(
            result.notFingerprintable
                == [noAmount, zeroAmount, noDate].map { reference(fixture, $0) })
    }

    @Test func contradictingDecisionsAreRejected() throws {
        let fixture = try AnalyticsFixture()
        let space = fixture.context.basis.spaceID
        let first = try evidence(fixture, externalID: nil)
        let second = try evidence(fixture, externalID: nil)
        let third = try evidence(fixture, externalID: nil)
        let eventX = ScopedReference<LedgerEvent>(spaceID: space, id: .init())
        let eventY = ScopedReference<LedgerEvent>(spaceID: space, id: .init())
        let items = [first, second, third]
        func attempt(_ decisions: [MatchDecision]) throws {
            _ = try EvidenceMatchingEngine.candidates(
                context: fixture.context, current: fixture.context.basis,
                records: EvidenceMatchingRecords(evidence: items, decisions: decisions))
        }
        let lonely = try decision(fixture, [first])
        #expect(throws: DomainValidationError.invalidValue("evidence separate decision")) { try attempt([lonely]) }

        let toX = try decision(fixture, [first, second], outcome: .matched(eventX))
        let toY = try decision(fixture, [first, third], outcome: .matched(eventY))
        #expect(throws: DomainValidationError.conflict) { try attempt([toX, toY]) }

        let separate = try decision(fixture, [second, first])
        #expect(throws: DomainValidationError.conflict) { try attempt([toX, separate]) }

        let sameEventAgain = try decision(fixture, [first, third], outcome: .matched(eventX))
        let apart = try decision(fixture, [second, third])
        try attempt([toX, sameEventAgain, apart])
    }

    @Test func identitiesGroupObservationsWhileFingerprintsOnlySuggest() throws {
        let fixture = try AnalyticsFixture()
        let first = try observation(fixture, externalID: "one")
        let revision = try observation(fixture, externalID: "one", revision: Revision(1))
        let other = try observation(fixture, externalID: "other")
        let result = try EvidenceMatchingEngine.candidates(
            context: fixture.context, current: fixture.context.basis,
            records: EvidenceMatchingRecords(evidence: [first, revision, other]))
        #expect(result.value?.identityGroups.count == 2)
        #expect(result.value?.candidates.count == 3)
        #expect(result.context.inputs.count == 3)
        #expect(result.value?.candidates.contains(where: { $0.basis == .stableIdentity }) == true)
        #expect(result.value?.candidates.contains(where: { $0.basis == .amountAndDate }) == true)
    }

    @Test func correctionAndTrashSuppressSuggestionsWithoutRemovingHistory() throws {
        let fixture = try AnalyticsFixture()
        let first = try observation(fixture, externalID: "one")
        let second = try observation(fixture, externalID: "two")
        let removed = try observation(
            fixture, externalID: "three", state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        let correction = try EvidenceLink(
            evidence: .init(spaceID: fixture.context.basis.spaceID, id: first.id),
            target: .event(.init(spaceID: fixture.context.basis.spaceID, id: .init())), relation: .correction)
        let result = try EvidenceMatchingEngine.candidates(
            context: fixture.context, current: fixture.context.basis,
            records: EvidenceMatchingRecords(evidence: [first, second, removed], correctionLinks: [correction]))
        #expect(result.value?.candidates.isEmpty == true)
        #expect(result.value?.records.evidence.count == 3)
    }

    @Test func candidateLimitFailsRatherThanTruncating() throws {
        let fixture = try AnalyticsFixture()
        let evidence = try ["one", "two", "three"].map { try observation(fixture, externalID: $0) }
        #expect(throws: DomainValidationError.self) {
            try EvidenceMatchingEngine.candidates(
                context: fixture.context, current: fixture.context.basis,
                records: EvidenceMatchingRecords(evidence: evidence), maximumCandidates: 2)
        }
    }

}
