import Foundation
import Testing
import VeyrandiCore

@Suite("Integration analysis consent")
struct AnalysisScopeTests {
    @Test("An AI request cannot widen the selected period")
    func widenedPeriod() throws {
        let spaceID = SpaceID()
        let october = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1), end: .init(year: 2026, month: 10, day: 31)
        )
        let wider = try FinancialDateRange(
            start: .init(year: 2026, month: 9, day: 1), end: october.end
        )
        let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity], period: october)
        let consent = try ConsentScope(
            owner: .init(),
            terms: .init(
                scope: scope, recipients: ["provider"], funding: .application,
                validity: .init(issuedAt: Date(timeIntervalSince1970: 100))
            )
        )
        let request = try AnalysisRequest(
            scope: .init(spaces: [spaceID], domains: [.activity], period: wider),
            recipients: ["provider"], funding: .application
        )
        #expect(throws: DomainValidationError.scopeMismatch) {
            try consent.requireAuthorized(request, at: Date(timeIntervalSince1970: 200))
        }
        let valid = try AnalysisRequest(scope: scope, recipients: ["provider"], funding: .application)
        try consent.requireAuthorized(valid, at: Date(timeIntervalSince1970: 200))
    }
    @Test("Private documents are disclosed only through the attachments domain")
    func privateDocumentsNeedAttachments() throws {
        #expect(throws: DomainValidationError.invalidValue("private documents without attachments")) {
            try AnalysisScope(spaces: [SpaceID()], domains: [.activity], includesPrivateDocuments: true)
        }
        let scope = try AnalysisScope(
            spaces: [SpaceID()], domains: [.activity, .attachments], includesPrivateDocuments: true)
        #expect(scope.includesPrivateDocuments)
        #expect(!(try AnalysisScope(spaces: [SpaceID()], domains: [.activity])).includesPrivateDocuments)
    }

    @Test("Recipient, model and language text is trimmed and never blank or hidden")
    func normalizedIdentifiers() throws {
        let spaceID = SpaceID()
        let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
        let validity = try GrantValidity(issuedAt: Date(timeIntervalSince1970: 100))
        for bad in ["  ", "", "pro\u{0007}vider", "pro\u{200B}vider"] {
            #expect(throws: DomainValidationError.self, "consent recipient \(bad.debugDescription)") {
                try ConsentTerms(scope: scope, recipients: [bad], funding: .application, validity: validity)
            }
            #expect(throws: DomainValidationError.self, "request recipient \(bad.debugDescription)") {
                try AnalysisRequest(scope: scope, recipients: [bad], funding: .application)
            }
            #expect(throws: DomainValidationError.self, "model \(bad.debugDescription)") {
                try AIProfile(provider: .init(), modelID: bad, funding: .application)
            }
            #expect(throws: DomainValidationError.self, "language \(bad.debugDescription)") {
                try ModelCapability(
                    profile: .init(), supportedLanguages: [bad], contextTokenLimit: 1,
                    observedAt: Date(timeIntervalSince1970: 100), supportsReadTools: true)
            }
        }
        let terms = try ConsentTerms(
            scope: scope, recipients: ["provider"], funding: .application, validity: validity)
        let consent = ConsentScope(owner: .init(), terms: terms)
        let padded = try AnalysisRequest(scope: scope, recipients: [" provider "], funding: .application)
        #expect(padded.recipients == ["provider"])
        try consent.requireAuthorized(padded, at: Date(timeIntervalSince1970: 200))
        let paddedTerms = try ConsentTerms(
            scope: scope, recipients: ["\nprovider\t"], funding: .application, validity: validity)
        #expect(paddedTerms.recipients == ["provider"])
        let otherCase = try AnalysisRequest(scope: scope, recipients: ["Provider"], funding: .application)
        #expect(throws: DomainValidationError.self) {
            try consent.requireAuthorized(otherCase, at: Date(timeIntervalSince1970: 200))
        }
        #expect(try AIProfile(provider: .init(), modelID: " model-1 ", funding: .application).modelID == "model-1")
        let capability = try ModelCapability(
            profile: .init(), supportedLanguages: [" en "], contextTokenLimit: 1,
            observedAt: Date(timeIntervalSince1970: 100), supportsReadTools: true)
        #expect(capability.supportedLanguages == ["en"])
    }

    @Test("A consent failure names the axis that failed")
    func consentFailureAxes() throws {
        let spaceID = SpaceID()
        let scope = try AnalysisScope(spaces: [spaceID], domains: [.activity])
        let wider = try AnalysisScope(spaces: [spaceID], domains: [.activity, .budgets])
        let payer = ServicePayer.userAccount(.init())
        let validity = try GrantValidity(
            issuedAt: Date(timeIntervalSince1970: 100), expiresAt: Date(timeIntervalSince1970: 300))
        let terms = try ConsentTerms(scope: scope, recipients: ["provider"], funding: payer, validity: validity)
        let consent = ConsentScope(owner: .init(), terms: terms)
        let now = Date(timeIntervalSince1970: 200)
        func request(
            scope requested: AnalysisScope? = nil, recipients: Set<String> = ["provider"],
            funding: ServicePayer? = nil
        ) throws -> AnalysisRequest {
            try AnalysisRequest(scope: requested ?? scope, recipients: recipients, funding: funding ?? payer)
        }
        try consent.requireAuthorized(request(), at: now)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try consent.requireAuthorized(request(scope: wider), at: now)
        }
        #expect(throws: DomainValidationError.invalidValue("unconsented recipient")) {
            try consent.requireAuthorized(request(recipients: ["provider", "other"]), at: now)
        }
        #expect(throws: DomainValidationError.invalidValue("unconsented funding")) {
            try consent.requireAuthorized(request(funding: .application), at: now)
        }
        #expect(throws: DomainValidationError.invalidValue("unconsented funding")) {
            try consent.requireAuthorized(request(funding: .userAccount(.init())), at: now)
        }
        let revoked = ConsentScope(id: consent.id, owner: consent.owner, terms: terms, revoked: true)
        #expect(throws: DomainValidationError.invalidState("consent revoked")) {
            try revoked.requireAuthorized(request(scope: wider, recipients: ["other"], funding: .application), at: now)
        }
        #expect(throws: DomainValidationError.expired) {
            try consent.requireAuthorized(
                request(scope: wider, recipients: ["other"]), at: Date(timeIntervalSince1970: 300))
        }
    }

    @Test("Provider capability observation and context cutoff require finite instants")
    func finiteObservations() {
        let invalid = Date(timeIntervalSince1970: .infinity)
        #expect(throws: DomainValidationError.self) {
            try ModelCapability(
                profile: .init(), supportedLanguages: ["EN"], contextTokenLimit: 1,
                observedAt: invalid, supportsReadTools: true)
        }
        #expect(throws: DomainValidationError.self) {
            try ContextManifest(run: .init(spaceID: SpaceID(), id: .init()), cutoff: invalid, inputs: [])
        }
        #expect(throws: DomainValidationError.self) {
            try StatisticalProvenance(
                publisher: "synthetic", seriesID: "series", releaseRevision: "1",
                publishedAt: Date(timeIntervalSince1970: 100), observedAt: invalid)
        }
        #expect(throws: DomainValidationError.self) {
            try EncryptedArchiveDescriptor(
                manifest: .init(spaces: [SpaceID()], families: [.ledger]),
                payload: .init(formatID: "synthetic", bytes: Data([1])), createdAt: invalid)
        }
        #expect(throws: DomainValidationError.self) {
            let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
            return try ReminderDelivery(
                metadata: metadata,
                reminder: .init(spaceID: metadata.spaceID, id: .init()),
                occurrence: .init(
                    date: FinancialDate(year: 2026, month: 10, day: 3), time: ReminderTimeOfDay(hour: 9, minute: 0)),
                state: .notified, deliveredAt: invalid)
        }
        #expect(throws: DomainValidationError.self) {
            try ProviderActionTerms(
                kind: .exchange, provider: .init(), sourceAccount: .init(spaceID: SpaceID(), id: .init()),
                amount: Money("100.00", currency: .usd), quoteExpiresAt: invalid)
        }
    }

}
