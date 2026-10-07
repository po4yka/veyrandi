import Foundation
import Testing
import VeyrandiCore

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

    @Test("A proposal accepts only a change that fits its target and needs unique evidence")
    func proposalConsistency() throws {
        let spaceID = SpaceID()
        let category = ScopedReference<VeyrandiCore.Category>(spaceID: spaceID, id: .init())
        let amount = Money(try ExactDecimal("12.50"), currency: .usd)
        let date = try FinancialDate(year: 2026, month: 10, day: 1)
        let targets: [(String, ProposalTarget)] = [
            ("event", .event(.init(spaceID: spaceID, id: .init()))),
            ("budget", .budget(.init(spaceID: spaceID, id: .init()))),
            ("plan", .plan(.init(spaceID: spaceID, id: .init()))),
            ("funding", .funding(.init(spaceID: spaceID, id: .init()))),
            ("recurrence", .recurrence(.init(spaceID: spaceID, id: .init()))),
            ("category", .category(category)),
        ]
        let allowed: [String: Set<String>] = [
            "event": ["note", "amount", "date", "classification"],
            "budget": ["note", "amount"],
            "plan": ["note", "amount", "date"],
            "funding": ["note", "funding"],
            "recurrence": ["note", "amount", "date"],
            "category": ["note"],
        ]
        let changes: [(String, ProposedChange)] = [
            ("note", .note("Reviewed change")), ("amount", .amount(amount)), ("date", .date(date)),
            ("classification", .classification(category)), ("funding", .funding(amount)),
        ]
        for (targetName, target) in targets {
            for (changeName, change) in changes {
                let make = {
                    try self.proposal(spaceID: spaceID, target: target, change: change)
                }
                if allowed[targetName]?.contains(changeName) == true {
                    _ = try make()
                } else {
                    #expect(throws: DomainValidationError.self, "\(changeName) on \(targetName)") { try make() }
                }
            }
        }
        let evidence = ScopedReference<SourceEvidence>(spaceID: spaceID, id: .init())
        #expect(throws: DomainValidationError.missingReference("proposal evidence")) {
            try self.proposal(spaceID: spaceID, change: .note("No evidence"), evidence: [])
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try self.proposal(spaceID: spaceID, change: .note("Twice"), evidence: [evidence, evidence])
        }
    }

    @Test("A proposal links only to an active validated run whose scope covers its target")
    func proposalRunLink() throws {
        let fixture = try AuthorizationFixture(runState: .validated)
        let linked = try proposal(spaceID: fixture.spaceID, run: fixture.run.id, change: .note("Note"))
        try linked.validate(run: fixture.run)

        let generating = try AuthorizationFixture(runState: .generating)
        let pending = try proposal(spaceID: generating.spaceID, run: generating.run.id, change: .note("Note"))
        #expect(throws: DomainValidationError.invalidState("run state")) { try pending.validate(run: generating.run) }
        #expect(throws: DomainValidationError.missingReference("analysis run")) {
            try linked.validate(run: generating.run)
        }
        for lifecycle in [LifecycleState.archived, .trashed(removedAt: Date(timeIntervalSince1970: 150))] {
            let inactive = try AuthorizationFixture(runState: .validated, runLifecycle: lifecycle)
            let stale = try proposal(spaceID: inactive.spaceID, run: inactive.run.id, change: .note("Note"))
            #expect(throws: DomainValidationError.invalidState("inactive run")) {
                try stale.validate(run: inactive.run)
            }
        }
        let budget = try proposal(
            spaceID: fixture.spaceID, run: fixture.run.id,
            target: .budget(.init(spaceID: fixture.spaceID, id: .init())), change: .note("Note"))
        #expect(throws: DomainValidationError.scopeMismatch) { try budget.validate(run: fixture.run) }
    }

    private func proposal(
        spaceID: SpaceID, run: EntityID<AnalysisRun> = .init(),
        target: ProposalTarget? = nil, change: ProposedChange,
        evidence: [ScopedReference<SourceEvidence>]? = nil
    ) throws -> AnalysisProposal {
        try AnalysisProposal(
            metadata: RecordMetadata(spaceID: spaceID), run: .init(spaceID: spaceID, id: run),
            target: target ?? .event(.init(spaceID: spaceID, id: .init())),
            terms: .init(
                expectedRevision: .initial, change: change,
                evidence: evidence ?? [.init(spaceID: spaceID, id: .init())]))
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
        let metadata = try RecordMetadata(spaceID: SpaceID())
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
        let metadata = try RecordMetadata(spaceID: SpaceID())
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
        let metadata = try RecordMetadata(spaceID: SpaceID())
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
        let metadata = try RecordMetadata(spaceID: SpaceID())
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

    private static let calculatedAt = Date(timeIntervalSince1970: 1_000)
    private static let cutoff = Date(timeIntervalSince1970: 2_000)

    private struct AuthorizationFixture {
        let spaceID = SpaceID()
        let principal: EntityID<LocalIdentity>
        let consent: ConsentScope
        let provider: ProviderProfile
        let profile: AIProfile
        let conversation: AIConversation
        let run: AnalysisRun
        let instant = Date(timeIntervalSince1970: 200)

        init(
            runState: AnalysisRunState = .preparing, runLifecycle: LifecycleState = .active,
            conversationLifecycle: LifecycleState = .active, route: ServiceRoute = .providerHosted,
            recipients: Set<String> = ["provider"], requestFunding: ServicePayer = .application,
            profileFunding: ServicePayer? = nil, principal: EntityID<LocalIdentity> = .init(),
            credentialOwner: EntityID<LocalIdentity>? = nil,
            consentOwner: EntityID<LocalIdentity>? = nil
        ) throws {
            self.principal = principal
            let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
            let terms = try ConsentTerms(
                scope: scope, recipients: ["provider"], funding: requestFunding,
                validity: .init(issuedAt: Date(timeIntervalSince1970: 100)))
            consent = ConsentScope(owner: consentOwner ?? principal, terms: terms)
            let credential = try credentialOwner.map {
                try CredentialReference(serviceID: "provider", owner: $0, authentication: .userAPIKey)
            }
            provider = try ProviderProfile(
                serviceID: "provider", label: "Synthetic", route: route, credential: credential)
            profile = try AIProfile(
                provider: provider.id, modelID: "model-1", funding: profileFunding ?? requestFunding)
            let created = Date(timeIntervalSince1970: 50)
            conversation = AIConversation(
                metadata: try RecordMetadata(spaceID: spaceID, createdAt: created, state: conversationLifecycle),
                profile: profile.id, consent: consent.id)
            run = try AnalysisRun(
                metadata: RecordMetadata(spaceID: spaceID, createdAt: created, state: runLifecycle),
                conversation: .init(spaceID: spaceID, id: conversation.id),
                request: .init(scope: scope, recipients: recipients, funding: requestFunding), runState: runState)
        }

        func validate(
            consent override: ConsentScope? = nil, profile otherProfile: AIProfile? = nil,
            provider otherProvider: ProviderProfile? = nil, principal otherPrincipal: EntityID<LocalIdentity>? = nil
        ) throws {
            try run.validate(
                .init(
                    consent: override ?? consent, conversation: conversation, profile: otherProfile ?? profile,
                    provider: otherProvider ?? provider),
                principal: otherPrincipal ?? principal, at: instant)
        }
    }

    private func contextSnapshot(
        metadata: RecordMetadata, period: FinancialDateRange?, records: [CalculationInputRevision] = [],
        disclosure: CalculationDisclosure? = nil, calculatedAt: Date = AnalysisRecordsTests.calculatedAt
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
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: read, calculatedAt: calculatedAt
        )
        .makeSnapshot(metadata: metadata, currentReadBasis: read)
    }
}
