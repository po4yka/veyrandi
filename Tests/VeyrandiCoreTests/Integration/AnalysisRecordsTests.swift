import Foundation
import Testing
import VeyrandiCore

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

    @Test("A run authorizes only while the run and its conversation are active and the run state is open")
    func runLifecycleAndState() throws {
        let removed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 150))
        let open: [AnalysisRunState] = [.preparing, .authorized, .generating, .provisional]
        let closed: [AnalysisRunState] = [.cancelled, .failed, .refused, .validated, .unknown]
        for state in open {
            let fixture = try AuthorizationFixture(runState: state)
            try fixture.validate()
        }
        for state in closed {
            let fixture = try AuthorizationFixture(runState: state)
            #expect(throws: DomainValidationError.self, "run state \(state)") { try fixture.validate() }
        }
        for lifecycle in [LifecycleState.archived, removed] {
            let archivedRun = try AuthorizationFixture(runLifecycle: lifecycle)
            #expect(throws: DomainValidationError.invalidState("inactive run")) { try archivedRun.validate() }
            let archivedConversation = try AuthorizationFixture(conversationLifecycle: lifecycle)
            #expect(throws: DomainValidationError.invalidState("inactive conversation")) {
                try archivedConversation.validate()
            }
        }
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
            try RecordMetadata(
                spaceID: metadata.spaceID, createdAt: metadata.createdAt,
                state: .trashed(removedAt: metadata.createdAt)),
        ] {
            let evaluation = try CalculationEvaluator.execute(
                program: snapshot.program, basis: snapshot.basis,
                currentReadBasis: snapshot.basis.readBasis, calculatedAt: snapshot.definition.calculatedAt)
            let invalid = try evaluation.makeSnapshot(
                metadata: changed, id: snapshot.id,
                currentReadBasis: snapshot.basis.readBasis)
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
        let pointer = EntityPointer(ScopedReference<VeyrandiCore.Attachment>(spaceID: metadata.spaceID, id: .init()))
        let snapshot = try contextSnapshot(
            metadata: metadata, period: nil,
            records: [.init(reference: pointer, revision: .initial, values: [])],
            disclosure: CalculationDisclosure(domains: [.activity, .attachments], includesPrivateDocuments: true))
        let publicScope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity, .attachments])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ResolvedContextInput(snapshot: snapshot, disclosure: publicScope)
        }
        let privateScope = try AnalysisScope(
            spaces: [metadata.spaceID], domains: [.activity, .attachments],
            includesPrivateDocuments: true)
        _ = try ResolvedContextInput(snapshot: snapshot, disclosure: privateScope)
    }

    @Test("Disclosure covers all retained input fields, including unused ones")
    func snapshotDisclosureMatchesAllCapturedFields() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: .init()))
        let snapshot = try contextSnapshot(
            metadata: metadata, period: nil,
            records: [
                .init(reference: reference, revision: .initial, values: [.label(name: "plan", value: "Synthetic plan")])
            ],
            disclosure: CalculationDisclosure(domains: [.plans]))
        let narrow = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ResolvedContextInput(snapshot: snapshot, disclosure: narrow)
        }
        let sufficient = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity, .plans])
        _ = try ResolvedContextInput(snapshot: snapshot, disclosure: sufficient)
    }

    @Test("Private-document classification remains required without an attachment root")
    func capturedPrivateFieldsCannotBeReclassifiedAsPublic() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: .init()))
        let record = CalculationInputRevision(
            reference: reference, revision: .initial,
            values: [.label(name: "document", value: "Synthetic summary")])
        let snapshot = try contextSnapshot(
            metadata: metadata, period: nil, records: [record],
            disclosure: CalculationDisclosure(domains: [.activity, .attachments], includesPrivateDocuments: true))
        let publicScope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity, .attachments])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ResolvedContextInput(snapshot: snapshot, disclosure: publicScope)
        }
        let privateScope = try AnalysisScope(
            spaces: [metadata.spaceID], domains: [.activity, .attachments],
            includesPrivateDocuments: true)
        _ = try ResolvedContextInput(snapshot: snapshot, disclosure: privateScope)
    }

    private struct AuthorizationFixture {
        let spaceID = SpaceID()
        let consent: ConsentScope
        let conversation: AIConversation
        let run: AnalysisRun
        let at = Date(timeIntervalSince1970: 200)

        init(
            runState: AnalysisRunState = .preparing, runLifecycle: LifecycleState = .active,
            conversationLifecycle: LifecycleState = .active
        ) throws {
            let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
            let terms = try ConsentTerms(
                scope: scope, recipients: ["provider"], funding: .application,
                validity: .init(issuedAt: Date(timeIntervalSince1970: 100)))
            consent = ConsentScope(owner: .init(), terms: terms)
            conversation = AIConversation(
                metadata: try RecordMetadata(
                    spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 50), state: conversationLifecycle),
                profile: .init(), consent: consent.id)
            run = try AnalysisRun(
                metadata: RecordMetadata(
                    spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 50), state: runLifecycle),
                conversation: .init(spaceID: spaceID, id: conversation.id),
                request: .init(scope: scope, recipients: ["provider"], funding: .application), runState: runState)
        }

        func validate() throws {
            try run.validate(consent: consent, conversation: conversation, at: at)
        }
    }

    private func contextSnapshot(
        metadata: RecordMetadata, period: FinancialDateRange?, records: [CalculationInputRevision] = [],
        disclosure: CalculationDisclosure? = nil
    ) throws -> CalculationSnapshot {
        let read = try CalculationReadBasis(
            spaceID: metadata.spaceID, principal: .init(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: metadata.spaceID, generation: .initial))
        let day = try FinancialDate(year: 2026, month: 10, day: 31)
        let inputs = try records.map { record in
            try ResolvedCalculationInput(
                record: record,
                metadata: RecordMetadata(spaceID: metadata.spaceID, revision: record.revision), readBasis: read,
                details: CalculationInputDetails(
                    dates: DateRoles(financialDate: day),
                    disclosure: disclosure ?? CalculationDisclosure(domains: [.activity])))
        }
        let query = try CalculationQuery(
            kind: .cashFlow, dates: .init(cutoff: day, period: period),
            reportingCurrency: .eur, selection: records.map(\.reference))
        let basis = try CalculationBasis(query: query, readBasis: read, inputs: inputs)
        let program = try CalculationProgram(
            formula: "context-fixture", instructions: [],
            output: .literal(.quantity(MoneyCalculations.quantity(Money("1", currency: .eur)))))
        return try CalculationEvaluator.execute(program: program, basis: basis, currentReadBasis: read)
            .makeSnapshot(metadata: metadata, currentReadBasis: read)
    }
}
