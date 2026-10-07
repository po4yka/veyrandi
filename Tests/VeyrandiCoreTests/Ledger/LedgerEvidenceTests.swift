import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger evidence records")
struct LedgerEvidenceTests {
    private let observedAt = Date(timeIntervalSince1970: 100)

    private func observation(
        amount: String? = "10", observedAt: Date? = nil, provenance: String = "Synthetic bank observation"
    ) throws -> EvidenceObservation {
        try EvidenceObservation(
            status: .pending, amount: amount.map { try Money($0, currency: .eur) },
            observedAt: observedAt ?? self.observedAt, provenance: provenance)
    }

    @Test("Evidence observations need provenance, entry precision and a finite time")
    func observationValidation() throws {
        #expect(throws: DomainValidationError.invalidValue("evidence provenance")) {
            try observation(provenance: "   ")
        }
        #expect(throws: DomainValidationError.precisionLoss) { try observation(amount: "10.005") }
        #expect(throws: DomainValidationError.invalidValue("observation time")) {
            try observation(observedAt: Date(timeIntervalSinceReferenceDate: .infinity))
        }
        #expect(throws: DomainValidationError.invalidValue("observation time")) {
            try observation(observedAt: Date(timeIntervalSinceReferenceDate: .nan))
        }
        _ = try observation()
        _ = try observation(amount: nil)
    }

    @Test("External identities reject blank text and treat a blank revision as none")
    func identityValidation() throws {
        for (source, account, external) in [("  ", "card", "1"), ("bank", "\n", "1"), ("bank", "card", " \t")] {
            #expect(throws: DomainValidationError.invalidValue("external evidence identity")) {
                try ExternalEvidenceIdentity(sourceID: source, sourceAccountID: account, externalID: external)
            }
        }
        let blank = try ExternalEvidenceIdentity(
            sourceID: "bank", sourceAccountID: "card", externalID: "1", externalRevision: "  ")
        let none = try ExternalEvidenceIdentity(sourceID: "bank", sourceAccountID: "card", externalID: "1")
        #expect(blank == none)
        #expect(blank.externalRevision == nil)
    }

    @Test("Manual evidence has no external identity and bank evidence may have none")
    func kindAndIdentity() throws {
        let fixture = try LedgerFixture()
        let identity = try ExternalEvidenceIdentity(sourceID: "bank", sourceAccountID: "card", externalID: "1")
        #expect(throws: DomainValidationError.invalidValue("manual evidence identity")) {
            try SourceEvidence(
                metadata: fixture.metadata, kind: .manual, externalIdentity: identity, observation: observation())
        }
        _ = try SourceEvidence(metadata: fixture.metadata, kind: .manual, observation: observation())
        _ = try SourceEvidence(metadata: fixture.metadata, kind: .bank, observation: observation())
        _ = try SourceEvidence(
            metadata: fixture.metadata, kind: .bank, externalIdentity: identity, observation: observation())
    }
}
