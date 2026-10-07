import Foundation
import Testing
import VeyrandiCore

@Suite("Integration outcomes and disclosure")
struct ServiceOutcomeTests {
    @Test("Negative or unknown usage cannot become a known zero charge")
    func usageValues() throws {
        #expect(throws: DomainValidationError.self) { try UsageAmounts(inputTokens: -1, outputTokens: 10) }
        #expect(throws: DomainValidationError.self) {
            try UsageAmounts(inputTokens: 1, outputTokens: 2, settledCost: Money("-0.01", currency: .usd))
        }
        let unknown = try UsageAmounts(inputTokens: 10, outputTokens: 20)
        #expect(unknown.settledCost == nil)
    }

    @Test("A usage record must match the run identity, space and funding")
    func usageRunLink() throws {
        let spaceID = SpaceID()
        let payer = ServicePayer.userAccount(.init())
        let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
        let run = try AnalysisRun(
            metadata: RecordMetadata(spaceID: spaceID), conversation: .init(spaceID: spaceID, id: .init()),
            request: .init(scope: scope, recipients: [], funding: payer))
        let amounts = try UsageAmounts(
            inputTokens: 10, outputTokens: 20, estimatedCost: Money("0.02", currency: .usd),
            settledCost: Money("0.018", currency: .eur))
        func record(run runID: EntityID<AnalysisRun>, funding: ServicePayer) throws -> UsageRecord {
            try UsageRecord(
                metadata: RecordMetadata(spaceID: spaceID), run: .init(spaceID: spaceID, id: runID),
                funding: funding, amounts: amounts)
        }
        try record(run: run.id, funding: payer).validate(run: run)
        #expect(throws: DomainValidationError.invalidValue("usage funding")) {
            try record(run: run.id, funding: .application).validate(run: run)
        }
        #expect(throws: DomainValidationError.invalidValue("usage funding")) {
            try record(run: run.id, funding: .userAccount(.init())).validate(run: run)
        }
        #expect(throws: DomainValidationError.missingReference("analysis run")) {
            try record(run: .init(), funding: payer).validate(run: run)
        }
    }

    @Test("A saved action requires its command result")
    func savedAction() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        #expect(throws: DomainValidationError.self) {
            try AutomationOutcome(
                metadata: metadata, invocation: .init(spaceID: spaceID, id: .init()), state: .saved
            )
        }
    }

    @Test("A generated workflow cannot use deterministic unattended posting")
    func automationReview() throws {
        let definition = try ActionDefinition(
            stableID: "review-funding", title: .init(english: "Review funding", russian: "Проверить средства"),
            kind: .reviewedWrite
        )
        let profile = AutomationProfile(
            metadata: try RecordMetadata(spaceID: SpaceID()), definition: definition.id,
            postingPolicy: .completeDeterministic
        )
        #expect(throws: DomainValidationError.self) { try profile.validate(action: definition) }
    }

    @Test("An unknown provider result cannot link a confirmed ledger event")
    func externalConfirmation() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let result = try AuthorizationResult(
            metadata: metadata, intent: .init(spaceID: spaceID, id: .init()), state: .unknown
        )
        let outcome = try ActionOutcomeEvidence(
            metadata: metadata, authorization: .init(spaceID: spaceID, id: result.id),
            acceptedEvent: .init(spaceID: spaceID, id: .init())
        )
        #expect(throws: DomainValidationError.self) { try outcome.validate(authorization: result) }
    }

    @Test("An excluded export reference must belong to covered spaces")
    func exportScope() throws {
        let foreign = EntityPointer(ScopedReference<LocalIdentity>(spaceID: SpaceID(), id: .init()))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CoverageManifest(spaces: [SpaceID()], families: [.ledger], excludedReferences: [foreign])
        }
    }

    @Test("Unknown statistical facts remain unavailable rather than precise")
    func factPrecision() throws {
        #expect(throws: DomainValidationError.self) {
            try FactResult(value: .unknown(reason: "missing comparable series"), precision: .point)
        }
        let fact = try FactResult(value: .unknown(reason: "missing comparable series"), precision: .unavailable)
        #expect(fact.precision == .unavailable)
    }

    @Test("A new-space restore retains source references with explicit destination mapping")
    func newSpaceRestore() throws {
        let sourceSpace = SpaceID()
        let destinationSpace = SpaceID()
        let reference = EntityPointer(ScopedReference<LocalIdentity>(spaceID: sourceSpace, id: .init()))
        let review = try RestoreReview(
            metadata: .init(spaceID: destinationSpace), archive: .init(), mode: .newSpace,
            selection: .init(sourceToDestination: [sourceSpace: destinationSpace], references: [reference])
        )
        #expect(review.selection.references.contains(reference))
        #expect(review.selection.sourceToDestination[sourceSpace] == destinationSpace)
    }

    @Test("Restore cannot select an explicitly excluded archive record")
    func excludedRestore() throws {
        let source = SpaceID()
        let ref = EntityPointer(ScopedReference<LedgerEvent>(spaceID: source, id: .init()))
        let archive = try EncryptedArchiveDescriptor(
            manifest: .init(spaces: [source], families: [.ledger], excludedReferences: [ref]), formatID: "synthetic",
            payload: .init(formatID: "synthetic", bytes: Data([1])), createdAt: Date())
        let destination = SpaceID()
        let review = try RestoreReview(
            metadata: .init(spaceID: destination), archive: archive.id, mode: .newSpace,
            selection: .init(sourceToDestination: [source: destination], references: [ref]))
        #expect(throws: DomainValidationError.scopeMismatch) { try review.validate(archive: archive) }
    }

    @Test("Restore requires typed family coverage and explicit draft/document flags")
    func restoreFamilyCoverage() throws {
        let source = SpaceID()
        let event = EntityPointer(ScopedReference<LedgerEvent>(spaceID: source, id: .init()))
        let wrongFamily = EntityPointer(ScopedReference<AIConversation>(spaceID: source, id: .init()))
        let draft = EntityPointer(ScopedReference<Draft>(spaceID: source, id: .init()))
        let attachment = EntityPointer(ScopedReference<VeyrandiCore.Attachment>(spaceID: source, id: .init()))
        let archive = try EncryptedArchiveDescriptor(
            manifest: .init(spaces: [source], families: [.ledger, .sourceEvidence, .attachments]),
            formatID: "synthetic", payload: .init(formatID: "synthetic", bytes: Data([1])), createdAt: Date())
        let destination = SpaceID()
        for rejected in [wrongFamily, draft, attachment] {
            let review = try RestoreReview(
                metadata: .init(spaceID: destination), archive: archive.id, mode: .newSpace,
                selection: .init(sourceToDestination: [source: destination], references: [rejected]))
            #expect(throws: DomainValidationError.scopeMismatch) { try review.validate(archive: archive) }
        }
        let valid = try RestoreReview(
            metadata: .init(spaceID: destination), archive: archive.id, mode: .newSpace,
            selection: .init(sourceToDestination: [source: destination], references: [event]))
        try valid.validate(archive: archive)
    }

}
