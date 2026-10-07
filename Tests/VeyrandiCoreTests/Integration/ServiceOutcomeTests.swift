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

    @Test("An automation profile authorizes only while active and only for a matching action")
    func automationProfileAuthority() throws {
        let spaceID = SpaceID()
        func action(_ kind: AutomationActionKind) throws -> ActionDefinition {
            try ActionDefinition(
                stableID: "action-\(kind)", title: .init(english: "Action", russian: "Действие"), kind: kind)
        }
        func profile(
            for action: ActionDefinition, policy: AutomationPostingPolicy, state: LifecycleState = .active
        ) throws -> AutomationProfile {
            AutomationProfile(
                metadata: try RecordMetadata(spaceID: spaceID, state: state), definition: action.id,
                postingPolicy: policy)
        }
        let write = try action(.deterministicWrite)
        for policy in [AutomationPostingPolicy.reviewed, .completeDeterministic] {
            for state in [LifecycleState.archived, .trashed(removedAt: Date().addingTimeInterval(3600))] {
                let inactive = try profile(for: write, policy: policy, state: state)
                #expect(throws: DomainValidationError.invalidState("inactive automation profile")) {
                    try inactive.validate(action: write)
                }
            }
        }
        try profile(for: write, policy: .completeDeterministic).validate(action: write)
        try profile(for: write, policy: .reviewed).validate(action: write)

        let query = try action(.query)
        #expect(throws: DomainValidationError.invalidState("posting policy needs a write action")) {
            try profile(for: query, policy: .completeDeterministic).validate(action: query)
        }
        let reviewed = try action(.reviewedWrite)
        #expect(throws: DomainValidationError.invalidState("unattended reviewed write")) {
            try profile(for: reviewed, policy: .completeDeterministic).validate(action: reviewed)
        }
        try profile(for: reviewed, policy: .reviewed).validate(action: reviewed)
        #expect(throws: DomainValidationError.missingReference("action definition")) {
            try profile(for: write, policy: .reviewed).validate(action: query)
        }
    }

    @Test("An invocation is current only for the access revision it expected")
    func invocationAccessCurrency() throws {
        let spaceID = SpaceID()
        let expected = AccessRevision(spaceID: spaceID, generation: Revision(2))
        let invocation = try ActionInvocation(
            metadata: RecordMetadata(spaceID: spaceID), binding: .init(spaceID: spaceID, id: .init()),
            operationID: UUID(), expectedAccess: expected)
        try invocation.requireCurrent(access: AccessRevision(spaceID: spaceID, generation: Revision(2)))
        #expect(throws: DomainValidationError.conflict) {
            try invocation.requireCurrent(access: AccessRevision(spaceID: spaceID, generation: Revision(3)))
        }
        #expect(throws: DomainValidationError.conflict) {
            try invocation.requireCurrent(access: AccessRevision(spaceID: SpaceID(), generation: Revision(2)))
        }
    }

    @Test("An approval needs recorded versions and stays current only while they match")
    func reviewCheckpoint() throws {
        let spaceID = SpaceID()
        let event = EntityPointer(ScopedReference<LedgerEvent>(spaceID: spaceID, id: .init()))
        let other = EntityPointer(ScopedReference<LedgerEvent>(spaceID: spaceID, id: .init()))
        func checkpoint(
            _ versions: [EntityPointer: Revision], state: ReviewState = .approved,
            lifecycle: LifecycleState = .active
        ) throws -> ReviewCheckpoint {
            try ReviewCheckpoint(
                metadata: RecordMetadata(spaceID: spaceID, state: lifecycle),
                invocation: .init(spaceID: spaceID, id: .init()), expectedVersions: versions, reviewState: state)
        }
        #expect(throws: DomainValidationError.invalidState("approval without versions")) {
            try checkpoint([:])
        }
        _ = try checkpoint([:], state: .needsReview)

        let approved = try checkpoint([event: Revision(1), other: Revision(4)])
        try approved.requireCurrent([event: Revision(1), other: Revision(4)])
        try approved.requireCurrent([
            event: Revision(1), other: Revision(4),
            EntityPointer(ScopedReference<LedgerEvent>(spaceID: spaceID, id: .init())): Revision(9),
        ])
        #expect(throws: DomainValidationError.conflict) {
            try approved.requireCurrent([event: Revision(2), other: Revision(4)])
        }
        #expect(throws: DomainValidationError.conflict) { try approved.requireCurrent([event: Revision(1)]) }
        for state in [ReviewState.rejected, .invalidated, .needsReview] {
            let closed = try checkpoint([event: Revision(1)], state: state)
            #expect(throws: DomainValidationError.invalidState("review not approved"), "\(state)") {
                try closed.requireCurrent([event: Revision(1)])
            }
        }
        for lifecycle in [LifecycleState.archived, .trashed(removedAt: Date().addingTimeInterval(3600))] {
            let inactive = try checkpoint([event: Revision(1)], lifecycle: lifecycle)
            #expect(throws: DomainValidationError.invalidState("inactive review checkpoint")) {
                try inactive.requireCurrent([event: Revision(1)])
            }
        }
    }

    @Test("An automation outcome agrees with the invocation and its command result")
    func automationOutcomeConsistency() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let invocation = try ActionInvocation(
            metadata: metadata, binding: .init(spaceID: spaceID, id: .init()), operationID: UUID(),
            expectedAccess: AccessRevision(spaceID: spaceID, generation: .initial))
        let event = LedgerEntityReference.event(.init(spaceID: spaceID, id: .init()))
        func result(operation: UUID? = nil, outcome: CommandOutcome) throws -> CommandResult {
            try CommandResult(
                metadata: metadata,
                identity: CommandIdentity(operationID: operation ?? invocation.operationID, payloadDigest: "digest"),
                outcome: outcome)
        }
        func outcome(_ state: AutomationOutcomeState, command: CommandResult?) throws -> AutomationOutcome {
            try AutomationOutcome(
                metadata: metadata, invocation: .init(spaceID: spaceID, id: invocation.id), state: state,
                command: command.map { .init(spaceID: spaceID, id: $0.id) })
        }
        let committed = try result(outcome: .committed([event]))
        let rejected = try result(outcome: .rejected(.conflict))
        let unresolved = try result(outcome: .unresolved("store unavailable"))
        let foreign = try result(operation: UUID(), outcome: .committed([event]))

        try outcome(.saved, command: committed).validate(invocation: invocation, command: committed)
        for bad in [rejected, unresolved] {
            let saved = try outcome(.saved, command: bad)
            #expect(throws: DomainValidationError.invalidState("saved automation without committed command")) {
                try saved.validate(invocation: invocation, command: bad)
            }
        }
        let wrongOperation = try outcome(.saved, command: foreign)
        #expect(throws: DomainValidationError.conflict) {
            try wrongOperation.validate(invocation: invocation, command: foreign)
        }
        for state in [AutomationOutcomeState.blocked, .draftCreated, .empty, .cancelled, .deferred] {
            let blocked = try outcome(state, command: committed)
            #expect(throws: DomainValidationError.invalidState("committed command without saved outcome"), "\(state)") {
                try blocked.validate(invocation: invocation, command: committed)
            }
        }
        for state in [AutomationOutcomeState.partial, .failed, .unknown] {
            for command in [rejected, unresolved, committed] {
                try outcome(state, command: command).validate(invocation: invocation, command: command)
            }
        }
        try outcome(.blocked, command: nil).validate(invocation: invocation, command: nil)
        let otherInvocation = try ActionInvocation(
            metadata: metadata, binding: .init(spaceID: spaceID, id: .init()), operationID: UUID(),
            expectedAccess: AccessRevision(spaceID: spaceID, generation: .initial))
        let blocked = try outcome(.blocked, command: nil)
        #expect(throws: DomainValidationError.missingReference("invocation")) {
            try blocked.validate(invocation: otherInvocation, command: nil)
        }
        let stale = try outcome(.partial, command: committed)
        #expect(throws: DomainValidationError.missingReference("command result")) {
            try stale.validate(invocation: invocation, command: rejected)
        }
        #expect(throws: DomainValidationError.missingReference("command result")) {
            try stale.validate(invocation: invocation, command: nil)
        }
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
            evidence: .init(spaceID: spaceID, id: .init()), acceptedEvent: .init(spaceID: spaceID, id: .init())
        )
        #expect(throws: DomainValidationError.invalidState("unconfirmed provider outcome")) {
            try outcome.validate(authorization: result)
        }
    }

    @Test("A confirmed provider result accepts its evidence and ledger event")
    func confirmedOutcome() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let result = try AuthorizationResult(
            metadata: metadata, intent: .init(spaceID: spaceID, id: .init()), state: .confirmed,
            providerReference: "ref-1")
        let outcome = try ActionOutcomeEvidence(
            metadata: metadata, authorization: .init(spaceID: spaceID, id: result.id),
            evidence: .init(spaceID: spaceID, id: .init()), acceptedEvent: .init(spaceID: spaceID, id: .init()))
        try outcome.validate(authorization: result)
        let other = try AuthorizationResult(
            metadata: metadata, intent: .init(spaceID: spaceID, id: .init()), state: .confirmed,
            providerReference: "ref-2")
        #expect(throws: DomainValidationError.missingReference("authorization result")) {
            try outcome.validate(authorization: other)
        }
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

    @Test("A provider quote must expire after the intent is created and cannot be used at its expiry")
    func quoteExpiry() throws {
        let spaceID = SpaceID()
        let createdAt = Date(timeIntervalSince1970: 1_000)
        let expiresAt = Date(timeIntervalSince1970: 1_600)
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: createdAt)
        let source = ScopedReference<Account>(spaceID: spaceID, id: .init())
        func terms(quoteExpiresAt: Date?) throws -> ProviderActionTerms {
            try ProviderActionTerms(
                kind: .exchange, provider: .init(), sourceAccount: source, amount: Money("100.00", currency: .usd),
                quoteExpiresAt: quoteExpiresAt)
        }
        for invalid in [createdAt, Date(timeIntervalSince1970: 999)] {
            #expect(throws: DomainValidationError.invalidValue("provider quote expiry")) {
                try ActionIntent(metadata: metadata, terms: terms(quoteExpiresAt: invalid))
            }
        }
        let intent = try ActionIntent(metadata: metadata, terms: terms(quoteExpiresAt: expiresAt))
        try intent.requireQuoteValid(at: Date(timeIntervalSince1970: 1_599))
        #expect(throws: DomainValidationError.expired) { try intent.requireQuoteValid(at: expiresAt) }
        #expect(throws: DomainValidationError.expired) {
            try intent.requireQuoteValid(at: Date(timeIntervalSince1970: 1_601))
        }
        let quoteless = try ActionIntent(metadata: metadata, terms: terms(quoteExpiresAt: nil))
        #expect(throws: DomainValidationError.missingReference("provider quote")) {
            try quoteless.requireQuoteValid(at: createdAt)
        }
    }

    @Test("Provider action terms enforce entry precision and the fields each kind needs")
    func providerActionTerms() throws {
        let spaceID = SpaceID()
        let provider = EntityID<ProviderProfile>()
        let source = ScopedReference<Account>(spaceID: spaceID, id: .init())
        let amount = try Money("100.00", currency: .usd)
        let quote = Date(timeIntervalSince1970: 1_600)
        // Entry precision: USD has two minor digits.
        #expect(throws: DomainValidationError.precisionLoss) {
            try ProviderActionTerms(
                kind: .payment, provider: provider, sourceAccount: source, amount: Money("10.005", currency: .usd))
        }
        // Payment, transfer and exchange need an amount and a source account.
        for kind in [ProviderActionKind.payment, .transfer, .exchange] {
            #expect(throws: DomainValidationError.missingReference("provider action amount")) {
                try ProviderActionTerms(kind: kind, provider: provider, sourceAccount: source)
            }
            #expect(throws: DomainValidationError.missingReference("provider action source account")) {
                try ProviderActionTerms(kind: kind, provider: provider, amount: amount)
            }
            _ = try ProviderActionTerms(kind: kind, provider: provider, sourceAccount: source, amount: amount)
        }
        // Only an exchange carries a quote.
        for kind in [ProviderActionKind.payment, .transfer, .mandate, .cardControl, .dispute, .cancellation] {
            #expect(throws: DomainValidationError.invalidValue("provider quote expiry")) {
                try ProviderActionTerms(
                    kind: kind, provider: provider, sourceAccount: source,
                    amount: [.cardControl, .cancellation].contains(kind) ? nil : amount, quoteExpiresAt: quote)
            }
        }
        _ = try ProviderActionTerms(
            kind: .exchange, provider: provider, sourceAccount: source, amount: amount, quoteExpiresAt: quote)
        // A card control and a cancellation carry no amount.
        for kind in [ProviderActionKind.cardControl, .cancellation] {
            #expect(throws: DomainValidationError.invalidValue("provider action amount")) {
                try ProviderActionTerms(kind: kind, provider: provider, sourceAccount: source, amount: amount)
            }
            _ = try ProviderActionTerms(kind: kind, provider: provider, sourceAccount: source)
        }
        // A dispute and a mandate accept an optional amount.
        for kind in [ProviderActionKind.dispute, .mandate] {
            _ = try ProviderActionTerms(kind: kind, provider: provider, amount: amount)
            _ = try ProviderActionTerms(kind: kind, provider: provider)
        }
    }

    @Test("An authorization result needs a provider reference once the provider has answered")
    func authorizationReference() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let intent = ScopedReference<ActionIntent>(spaceID: spaceID, id: .init())
        for state in [ExternalActionState.confirmed, .pending] {
            #expect(throws: DomainValidationError.missingReference("provider action reference")) {
                try AuthorizationResult(metadata: metadata, intent: intent, state: state)
            }
            for blank in ["", "   ", "\n"] {
                #expect(throws: DomainValidationError.self) {
                    try AuthorizationResult(metadata: metadata, intent: intent, state: state, providerReference: blank)
                }
            }
            let result = try AuthorizationResult(
                metadata: metadata, intent: intent, state: state, providerReference: " ref-1 ")
            #expect(result.providerReference == "ref-1")
        }
        #expect(throws: DomainValidationError.invalidState("draft authorization result")) {
            try AuthorizationResult(metadata: metadata, intent: intent, state: .draft, providerReference: "ref-1")
        }
        for state in [ExternalActionState.handedOff, .failed, .cancelled, .unknown] {
            let result = try AuthorizationResult(metadata: metadata, intent: intent, state: state)
            #expect(result.providerReference == nil)
        }
    }

    @Test("An accepted ledger event needs source evidence and an active confirmed result")
    func outcomeEvidence() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let result = try AuthorizationResult(
            metadata: metadata, intent: .init(spaceID: spaceID, id: .init()), state: .confirmed,
            providerReference: "ref-1")
        let authorization = ScopedReference<AuthorizationResult>(spaceID: spaceID, id: result.id)
        #expect(throws: DomainValidationError.missingReference("source evidence")) {
            try ActionOutcomeEvidence(
                metadata: metadata, authorization: authorization,
                acceptedEvent: .init(spaceID: spaceID, id: .init()))
        }
        let outcome = try ActionOutcomeEvidence(
            metadata: metadata, authorization: authorization, evidence: .init(spaceID: spaceID, id: .init()),
            acceptedEvent: .init(spaceID: spaceID, id: .init()))
        try outcome.validate(authorization: result)
        // Evidence without an accepted event stays valid.
        _ = try ActionOutcomeEvidence(
            metadata: metadata, authorization: authorization, evidence: .init(spaceID: spaceID, id: .init()))
        let trashed = try AuthorizationResult(
            id: result.id,
            metadata: RecordMetadata(spaceID: spaceID, state: .trashed(removedAt: Date().addingTimeInterval(3600))),
            intent: result.intent, state: .confirmed, providerReference: "ref-1")
        #expect(throws: DomainValidationError.invalidState("trashed authorization result")) {
            try outcome.validate(authorization: trashed)
        }
    }
}
