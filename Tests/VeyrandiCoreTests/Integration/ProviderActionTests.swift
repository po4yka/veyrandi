import Foundation
import Testing
import VeyrandiCore

@Suite("Integration provider actions")
struct ProviderActionTests {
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
            metadata: RecordMetadata.fixture(
                spaceID: spaceID, state: .trashed(removedAt: Date().addingTimeInterval(3600))),
            intent: result.intent, state: .confirmed, providerReference: "ref-1")
        #expect(throws: DomainValidationError.invalidState("trashed authorization result")) {
            try outcome.validate(authorization: trashed)
        }
    }
}
