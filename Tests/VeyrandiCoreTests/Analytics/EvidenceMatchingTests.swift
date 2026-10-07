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
        let first = SourceEvidence(
            metadata: metadata, kind: .bank,
            externalIdentity: try ExternalEvidenceIdentity(
                sourceID: "bank", sourceAccountID: "card", externalID: "1"), observation: observation)
        let second = SourceEvidence(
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
        let metadata = try RecordMetadata(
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
        externalRevision: String? = nil, state: LifecycleState = .active
    ) throws -> SourceEvidence {
        let metadata = try RecordMetadata(
            spaceID: fixture.context.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state)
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
