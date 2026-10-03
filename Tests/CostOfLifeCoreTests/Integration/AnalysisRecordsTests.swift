import CostOfLifeCore
import Foundation
import Testing

@Suite("Integration analysis records")
struct AnalysisRecordsTests {
    @Test("A run cannot replace its approved conversation consent")
    func consentIdentity() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
        let terms = try ConsentTerms(
            scope: scope, recipients: ["provider"], funding: .application,
            validity: .init(issuedAt: Date(timeIntervalSince1970: 100))
        )
        let consent = ConsentScope(owner: .init(), terms: terms)
        let otherConsent = ConsentScope(owner: .init(), terms: terms)
        let conversation = AIConversation(metadata: metadata, profile: .init(), consent: consent.id)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: spaceID, id: conversation.id),
            request: .init(scope: scope, recipients: ["provider"], funding: .application)
        )
        #expect(throws: DomainValidationError.missingReference("conversation consent")) {
            try run.validate(consent: otherConsent, conversation: conversation, at: Date(timeIntervalSince1970: 200))
        }
        try run.validate(consent: consent, conversation: conversation, at: Date(timeIntervalSince1970: 200))
    }

    @Test("Proposal evidence cannot reference a different space")
    func proposalEvidenceScope() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try AnalysisProposal(
                metadata: metadata, run: .init(spaceID: spaceID, id: .init()),
                target: .event(.init(spaceID: spaceID, id: .init())),
                terms: .init(
                    expectedRevision: .initial, change: .note("Reviewed change"),
                    evidence: [.init(spaceID: SpaceID(), id: .init())]
                )
            )
        }
    }

    @Test("An all-history snapshot cannot enter bounded AI context through a claimed period")
    func resolvedSnapshotPeriod() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let period = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1),
            end: .init(year: 2026, month: 10, day: 31))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity], period: period)
        let run = try AnalysisRun(
            metadata: metadata,
            conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let snapshot = try contextSnapshot(metadata: metadata, period: nil)
        let input = SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id),
            revision: snapshot.metadata.revision, domain: .activity)
        let manifest = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Date(), inputs: [input])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try manifest.validate(run: run, resolvedInputs: [.init(snapshot: snapshot, disclosure: scope)])
        }
    }

    @Test("Resolved context checks identity, revision, lifecycle and declared field scope")
    func resolvedSnapshotIntegrity() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let period = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1),
            end: .init(year: 2026, month: 10, day: 31))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity], period: period)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let snapshot = try contextSnapshot(metadata: metadata, period: period)
        let input = SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id), revision: .initial, domain: .activity)
        let manifest = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Date(), inputs: [input])
        try manifest.validate(run: run, resolvedInputs: [.init(snapshot: snapshot, disclosure: scope)])
        let wrongID = try contextSnapshot(metadata: metadata, period: period)
        #expect(throws: DomainValidationError.self) {
            try manifest.validate(run: run, resolvedInputs: [.init(snapshot: wrongID, disclosure: scope)])
        }
        for changed in [
            try RecordMetadata(spaceID: metadata.spaceID, revision: Revision(1)),
            try RecordMetadata(spaceID: metadata.spaceID, state: .trashed(removedAt: Date())),
        ] {
            let invalid = try CalculationSnapshot(
                id: snapshot.id, metadata: changed,
                definition: snapshot.definition, inputs: snapshot.inputs, result: snapshot.result)
            #expect(throws: DomainValidationError.self) {
                try manifest.validate(run: run, resolvedInputs: [.init(snapshot: invalid, disclosure: scope)])
            }
        }
        let privateFields = try AnalysisScope(
            spaces: [metadata.spaceID], domains: [.activity], period: period,
            includesPrivateDocuments: true)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try manifest.validate(run: run, resolvedInputs: [.init(snapshot: snapshot, disclosure: privateFields)])
        }
    }

    @Test("Resolved attachment inputs require private-document scope")
    func resolvedPrivateAttachment() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let pointer = EntityPointer(ScopedReference<CostOfLifeCore.Attachment>(spaceID: metadata.spaceID, id: .init()))
        let base = try contextSnapshot(metadata: metadata, period: nil)
        let snapshot = try CalculationSnapshot(
            metadata: metadata, definition: base.definition,
            inputs: [.init(reference: pointer, revision: .initial, values: [])], result: base.result)
        let publicScope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity, .attachments])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ResolvedContextInput(snapshot: snapshot, disclosure: publicScope)
        }
        let privateScope = try AnalysisScope(
            spaces: [metadata.spaceID], domains: [.activity, .attachments],
            includesPrivateDocuments: true)
        _ = try ResolvedContextInput(snapshot: snapshot, disclosure: privateScope)
    }

    private func contextSnapshot(metadata: RecordMetadata, period: FinancialDateRange?) throws -> CalculationSnapshot {
        try CalculationSnapshot(
            metadata: metadata,
            definition: .init(
                formula: "synthetic", formulaVersion: .initial,
                query: .init(
                    kind: .cashFlow, dates: .init(cutoff: .init(year: 2026, month: 10, day: 31), period: period),
                    reportingCurrency: .eur), calculatedAt: Date()), inputs: [],
            result: .init(value: .money(Money("1", currency: .eur)), coverage: .complete))
    }

}
