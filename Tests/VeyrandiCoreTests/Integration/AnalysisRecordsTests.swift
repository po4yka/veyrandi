import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Integration analysis records")
struct AnalysisRecordsTests {
    @Test("A run cannot replace its approved conversation consent")
    func consentIdentity() throws {
        let fixture = try AuthorizationFixture()
        let otherConsent = ConsentScope(owner: fixture.principal, terms: fixture.consent.terms)
        #expect(throws: DomainValidationError.missingReference("conversation consent")) {
            try fixture.validate(consent: otherConsent)
        }
        try fixture.validate()
    }

    @Test("The AI profile, provider and funding must match the conversation and the request")
    func profileProviderFunding() throws {
        let funded = try AuthorizationFixture(requestFunding: .application, profileFunding: .userAccount(.init()))
        #expect(throws: DomainValidationError.invalidValue("profile funding")) { try funded.validate() }

        let fixture = try AuthorizationFixture()
        let otherProfile = try AIProfile(provider: fixture.provider.id, modelID: "model-1", funding: .application)
        #expect(throws: DomainValidationError.missingReference("ai profile")) {
            try fixture.validate(profile: otherProfile)
        }
        let otherProvider = try ProviderProfile(serviceID: "provider", label: "Other", route: .providerHosted)
        #expect(throws: DomainValidationError.missingReference("provider profile")) {
            try fixture.validate(provider: otherProvider)
        }
        try fixture.validate()
    }

    @Test("A remote provider must appear in the request recipients and a local one needs none")
    func providerRecipients() throws {
        for route in [ServiceRoute.providerHosted, .direct] {
            let empty = try AuthorizationFixture(route: route, recipients: [])
            #expect(throws: DomainValidationError.invalidValue("provider recipient")) { try empty.validate() }
            let other = try AuthorizationFixture(route: route, recipients: ["other"])
            #expect(throws: DomainValidationError.invalidValue("provider recipient")) { try other.validate() }
            try AuthorizationFixture(route: route, recipients: ["provider"]).validate()
        }
        try AuthorizationFixture(route: .local, recipients: []).validate()
    }

    @Test("The acting principal must own the consent and any provider credential")
    func actingPrincipal() throws {
        let fixture = try AuthorizationFixture()
        try fixture.validate(principal: fixture.principal)
        #expect(throws: DomainValidationError.invalidValue("consent owner")) {
            try fixture.validate(principal: .init())
        }
        let foreignConsent = try AuthorizationFixture(consentOwner: .init())
        #expect(throws: DomainValidationError.invalidValue("consent owner")) { try foreignConsent.validate() }

        let foreignCredential = try AuthorizationFixture(route: .direct, credentialOwner: .init())
        #expect(throws: DomainValidationError.invalidValue("credential owner")) { try foreignCredential.validate() }
        let owner = EntityID<LocalIdentity>()
        try AuthorizationFixture(route: .direct, principal: owner, credentialOwner: owner).validate()
    }

    @Test("A user-account payer other than the consent owner stays authorized")
    func payerIsIndependentOfAuthority() throws {
        let payer = ServicePayer.userAccount(.init())
        try AuthorizationFixture(requestFunding: payer).validate()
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

    @Test("An all-history snapshot cannot enter bounded AI context through a claimed period")
    func resolvedSnapshotPeriod() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let period = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1),
            end: .init(year: 2026, month: 10, day: 31))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity], period: period)
        let run = try AnalysisRun(
            metadata: metadata,
            conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let snapshot = try contextSnapshot(metadata: metadata, period: nil)
        let input = try SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id),
            revision: snapshot.metadata.revision, domains: [.activity])
        let manifest = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Self.cutoff, inputs: [input])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try manifest.validate(run: run, resolvedInputs: [.init(snapshot: snapshot, disclosure: scope)])
        }
    }

    @Test("Resolved context checks identity, revision, lifecycle and declared field scope")
    func resolvedSnapshotIntegrity() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let period = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1),
            end: .init(year: 2026, month: 10, day: 31))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity], period: period)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let snapshot = try contextSnapshot(metadata: metadata, period: period)
        let input = try SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id), revision: .initial, domains: [.activity])
        let manifest = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Self.cutoff, inputs: [input])
        try manifest.validate(run: run, resolvedInputs: [.init(snapshot: snapshot, disclosure: scope)])
        let wrongID = try contextSnapshot(metadata: metadata, period: period)
        #expect(throws: DomainValidationError.self) {
            try manifest.validate(run: run, resolvedInputs: [.init(snapshot: wrongID, disclosure: scope)])
        }
        let revised = try RecordMetadata(
            spaceID: metadata.spaceID, revision: Revision(1), createdAt: metadata.createdAt)
        let trashed = try RecordMetadata.fixture(
            spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: .trashed(removedAt: metadata.createdAt))
        let evaluation = try CalculationEvaluator.execute(
            program: snapshot.program, basis: snapshot.basis,
            currentReadBasis: snapshot.basis.readBasis, calculatedAt: snapshot.definition.calculatedAt)
        for (changed, expected) in [
            (revised, DomainValidationError.conflict),
            (trashed, DomainValidationError.invalidState("trashed context snapshot")),
        ] {
            #expect(throws: DomainValidationError.invalidState("snapshot metadata")) {
                try evaluation.makeSnapshot(
                    metadata: changed, id: snapshot.id, currentReadBasis: snapshot.basis.readBasis)
            }
            let stored = CalculationSnapshot(id: snapshot.id, metadata: changed, evaluation: evaluation)
            #expect(throws: expected) {
                try manifest.validate(run: run, resolvedInputs: [.init(snapshot: stored, disclosure: scope)])
            }
        }
        let attachmentDomains: Set<FinancialDomain> = [.activity, .attachments]
        let openScope = try AnalysisScope(spaces: [metadata.spaceID], domains: attachmentDomains, period: period)
        let openRun = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: openScope, recipients: [], funding: .application))
        let openInput = try SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id), revision: .initial, domains: attachmentDomains)
        let openManifest = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: openRun.id), cutoff: Self.cutoff, inputs: [openInput])
        let privateFields = try AnalysisScope(
            spaces: [metadata.spaceID], domains: attachmentDomains, period: period, includesPrivateDocuments: true)
        try openManifest.validate(run: openRun, resolvedInputs: [.init(snapshot: snapshot, disclosure: openScope)])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try openManifest.validate(
                run: openRun, resolvedInputs: [.init(snapshot: snapshot, disclosure: privateFields)])
        }
    }

    @Test("A context cutoff cannot precede the snapshots it covers")
    func manifestCutoff() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity])
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let snapshot = try contextSnapshot(metadata: metadata, period: nil)
        let input = try SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id), revision: .initial, domains: [.activity])
        let resolved = [try ResolvedContextInput(snapshot: snapshot, disclosure: scope)]
        let early = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id),
            cutoff: Self.calculatedAt.addingTimeInterval(-1), inputs: [input])
        #expect(throws: DomainValidationError.invalidState("context cutoff")) {
            try early.validate(run: run, resolvedInputs: resolved)
        }
        let exact = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Self.calculatedAt, inputs: [input])
        try exact.validate(run: run, resolvedInputs: resolved)
    }

    @Test("A snapshot whose financial cutoff lies after the manifest cutoff is rejected")
    func manifestFinancialCutoff() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity])
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let earlier = Date(timeIntervalSince1970: 1_790_769_600)
        let snapshot = try contextSnapshot(metadata: metadata, period: nil, calculatedAt: earlier)
        let input = try SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id), revision: .initial, domains: [.activity])
        let resolved = [try ResolvedContextInput(snapshot: snapshot, disclosure: scope)]
        let future = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: earlier, inputs: [input])
        #expect(throws: DomainValidationError.invalidState("context financial cutoff")) {
            try future.validate(run: run, resolvedInputs: resolved)
        }
        let slack = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: earlier.addingTimeInterval(30 * 86_400),
            inputs: [input])
        try slack.validate(run: run, resolvedInputs: resolved)
    }

    @Test("A manifest cannot list a domain as both an input and an omission")
    func manifestOverlapAtConstruction() throws {
        let spaceID = SpaceID()
        let input = try SnapshotReference(
            snapshot: .init(spaceID: spaceID, id: .init()), revision: .initial, domains: [.activity])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ContextManifest(
                run: .init(spaceID: spaceID, id: .init()), cutoff: Self.cutoff, inputs: [input],
                omittedDomains: [.activity])
        }
    }

    @Test("A manifest names every requested domain as an input or an omission")
    func manifestDomainCoverage() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity, .budgets])
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let runReference = ScopedReference<AnalysisRun>(spaceID: metadata.spaceID, id: run.id)
        let snapshot = try contextSnapshot(metadata: metadata, period: nil)
        let input = try SnapshotReference(
            snapshot: .init(spaceID: metadata.spaceID, id: snapshot.id), revision: .initial, domains: [.activity])
        let disclosed = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity])
        let resolved = [try ResolvedContextInput(snapshot: snapshot, disclosure: disclosed)]

        let partial = try ContextManifest(run: runReference, cutoff: Self.cutoff, inputs: [input])
        #expect(throws: DomainValidationError.missingReference("context domain")) {
            try partial.validate(run: run, resolvedInputs: resolved)
        }
        let omitted = try ContextManifest(
            run: runReference, cutoff: Self.cutoff, inputs: [input], omittedDomains: [.budgets])
        try omitted.validate(run: run, resolvedInputs: resolved)

        let empty = try ContextManifest(run: runReference, cutoff: Self.cutoff, inputs: [])
        #expect(throws: DomainValidationError.missingReference("context domain")) {
            try empty.validate(run: run, resolvedInputs: [])
        }
        let allOmitted = try ContextManifest(
            run: runReference, cutoff: Self.cutoff, inputs: [], omittedDomains: [.activity, .budgets])
        try allOmitted.validate(run: run, resolvedInputs: [])
    }

    @Test("An input names every domain that its resolved snapshot discloses")
    func manifestInputDomains() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let pointer = EntityPointer(ScopedReference<VeyrandiCore.Attachment>(spaceID: metadata.spaceID, id: .init()))
        let snapshot = try contextSnapshot(
            metadata: metadata, period: nil,
            records: [.init(reference: pointer, revision: .initial, values: [])],
            disclosure: CalculationDisclosure(domains: [.activity, .attachments], includesPrivateDocuments: true))
        let scope = try AnalysisScope(
            spaces: [metadata.spaceID], domains: [.activity, .attachments], includesPrivateDocuments: true)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: metadata.spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: .application))
        let resolved = [try ResolvedContextInput(snapshot: snapshot, disclosure: scope)]
        let reference = ScopedReference<CalculationSnapshot>(spaceID: metadata.spaceID, id: snapshot.id)
        let partial = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Self.cutoff,
            inputs: [try SnapshotReference(snapshot: reference, revision: .initial, domains: [.activity])],
            omittedDomains: [])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try partial.validate(run: run, resolvedInputs: resolved)
        }
        let allDomains = try SnapshotReference(
            snapshot: reference, revision: .initial, domains: [.activity, .attachments])
        let full = try ContextManifest(
            run: .init(spaceID: metadata.spaceID, id: run.id), cutoff: Self.cutoff, inputs: [allDomains])
        try full.validate(run: run, resolvedInputs: resolved)
        #expect(throws: DomainValidationError.invalidValue("snapshot domains")) {
            try SnapshotReference(snapshot: reference, revision: .initial, domains: [])
        }
    }

    @Test("Resolved attachment inputs require private-document scope")
    func resolvedPrivateAttachment() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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

    @Test("A disclosure that lists more spaces still accepts a snapshot from one space")
    func disclosureListingExtraSpaces() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: .init()))
        let snapshot = try contextSnapshot(
            metadata: metadata, period: nil,
            records: [.init(reference: reference, revision: .initial, values: [])])
        let both = try AnalysisScope(spaces: [metadata.spaceID, SpaceID()], domains: [.activity])
        let input = try ResolvedContextInput(snapshot: snapshot, disclosure: both)
        #expect(input.snapshot.inputs.map(\.reference) == [reference])
    }

    @Test("Retained inputs must lie inside the disclosed period")
    func retainedInputDates() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let october = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1), end: .init(year: 2026, month: 10, day: 31))
        let scope = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity], period: october)
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: metadata.spaceID, id: .init()))
        let record = CalculationInputRevision(reference: reference, revision: .initial, values: [])
        func snapshot(inputDay: FinancialDate?, dated: Bool = true) throws -> CalculationSnapshot {
            try contextSnapshot(
                metadata: metadata, period: october, records: [record], inputDay: inputDay, dated: dated)
        }
        let september = try FinancialDate(year: 2026, month: 9, day: 30)
        let november = try FinancialDate(year: 2026, month: 11, day: 1)
        let middle = try FinancialDate(year: 2026, month: 10, day: 15)
        for outside in [september, november] {
            #expect(throws: DomainValidationError.scopeMismatch, "\(outside)") {
                try ResolvedContextInput(snapshot: snapshot(inputDay: outside), disclosure: scope)
            }
        }
        _ = try ResolvedContextInput(snapshot: snapshot(inputDay: middle), disclosure: scope)
        _ = try ResolvedContextInput(snapshot: snapshot(inputDay: nil, dated: false), disclosure: scope)
        let unbounded = try AnalysisScope(spaces: [metadata.spaceID], domains: [.activity])
        _ = try ResolvedContextInput(snapshot: snapshot(inputDay: september), disclosure: unbounded)
    }

    private static let calculatedAt = Date(timeIntervalSince1970: 1_793_491_200)
    private static let cutoff = calculatedAt.addingTimeInterval(1_000)

    private func contextSnapshot(
        metadata: RecordMetadata, period: FinancialDateRange?, records: [CalculationInputRevision] = [],
        disclosure: CalculationDisclosure? = nil, inputDay: FinancialDate? = nil, dated: Bool = true,
        calculatedAt: Date = AnalysisRecordsTests.calculatedAt
    ) throws -> CalculationSnapshot {
        let read = try CalculationReadBasis(
            spaceID: metadata.spaceID, principal: .init(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: metadata.spaceID, generation: .initial))
        let day = try FinancialDate(year: 2026, month: 10, day: 31)
        let inputs = try records.map { record in
            try ResolvedCalculationInput(
                record: record,
                metadata: RecordMetadata(
                    spaceID: metadata.spaceID, revision: record.revision, createdAt: metadata.createdAt),
                readBasis: read,
                details: CalculationInputDetails(
                    dates: dated
                        ? DateRoles(financialDate: inputDay ?? day, recordedAt: Date(timeIntervalSince1970: 0)) : nil,
                    disclosure: disclosure ?? CalculationDisclosure(domains: [.activity])))
        }
        let query = try CalculationQuery(
            kind: .cashFlow, dates: .init(cutoff: day, period: period),
            reportingCurrency: .eur, selection: records.map(\.reference))
        let basis = try CalculationBasis(query: query, readBasis: read, inputs: inputs)
        let program = try CalculationProgram(
            formula: "context-fixture", instructions: [],
            output: .literal(.quantity(MoneyCalculations.quantity(Money("1", currency: .eur)))))
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: read, calculatedAt: calculatedAt
        )
        .makeSnapshot(metadata: metadata, currentReadBasis: read)
    }
}
