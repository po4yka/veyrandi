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
                formatID: "synthetic", payload: .init(formatID: "synthetic", bytes: Data([1])), createdAt: invalid)
        }
        #expect(throws: DomainValidationError.self) {
            let metadata = try RecordMetadata(spaceID: SpaceID())
            return try ReminderDelivery(
                metadata: metadata,
                reminder: .init(spaceID: metadata.spaceID, id: .init()), state: .notified, deliveredAt: invalid)
        }
        #expect(throws: DomainValidationError.self) {
            try ProviderActionTerms(kind: .payment, provider: .init(), quoteExpiresAt: invalid)
        }
    }

}
