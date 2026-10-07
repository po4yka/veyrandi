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
