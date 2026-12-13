import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Current native Data snapshot")
struct NativeDataArchiveTests {
    @Test("Current snapshot retains real ledger, pending reviews, draft inputs, person choices and analysis provenance")
    func completeSnapshotRoundTrip() async throws {
        let fixture = try await NativeAnalysisDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let read = try await fixture.repository.read(spaceID: fixture.request.run.metadata.spaceID)
        let unit = try #require(read.ledger.units.first)
        let now = Date()
        var draft = NativeEntryDraft(
            spaceID: read.basis.spaceID, date: fixture.request.cutoff, inputLocaleIdentifier: "en_US")
        draft.amountText = "12.50"
        draft.source = .init(spaceID: read.basis.spaceID, id: unit.id)
        draft.note = unit.id.rawValue.uuidString
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("12.50", currency: .eur)), read: read,
            deviceID: UUID(), instant: now)
        draft.prepared = prepared
        draft.originalUnits = read.ledger.units
        let review = try NativeReviewedLedgerCommand(command: prepared.command, source: read, preparedAt: now)
        let draftURL = fixture.directory.appending(path: "drafts.sqlite")
        let draftStore = try SwiftDataEntryDraftStore(storeURL: draftURL, spaceID: read.basis.spaceID)
        try await draftStore.save(draft)
        let reopenedDrafts = try SwiftDataEntryDraftStore(storeURL: draftURL, spaceID: read.basis.spaceID)
        let drafts = try await reopenedDrafts.read(spaceID: read.basis.spaceID)
        let history = try SwiftDataAnalysisHistoryStore(
            storeURL: fixture.directory.appending(path: "analysis.sqlite"),
            spaceID: fixture.request.run.metadata.spaceID)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: ArchiveBoundaryModel(), history: history, now: Date.init)
        let facts = try await service.prepare(fixture.request)
        let delivery = try await service.perform(facts)
        guard case .saved = delivery else {
            Issue.record("Controlled analysis boundary did not retain history"); return
        }
        let rows = try await history.records(
            spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: read.basis.storeID)
        let preferences = try makePreferences(unit: unit, cutoff: fixture.request.cutoff)
        let snapshot = try NativeDataBookSnapshot(
            source: read,
            connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: drafts, analysis: rows, commandReviews: [review], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))))
        let archive = try NativeDataArchive(
            capturedAt: now, books: [snapshot], preferences: preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let encoded = try NativeDataArchiveCodec.encode(archive)
        let decoded = try NativeDataArchiveCodec.decode(encoded)
        let object = try JSONSerialization.jsonObject(with: encoded)
        let spaced = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted])
        #expect(try NativeDataArchiveCodec.decode(spaced) == archive)
        let extra = Data("{\"unexpected\":true,".utf8) + encoded.dropFirst()
        #expect(throws: LedgerPersistenceError.invalidArchive) { try NativeDataArchiveCodec.decode(extra) }
        let repeated = Data("{\"format\":\"veyrandi-native-data\",".utf8) + encoded.dropFirst()
        #expect(throws: LedgerPersistenceError.invalidArchive) { try NativeDataArchiveCodec.decode(repeated) }
        #expect(decoded == archive)
        #expect(decoded.books.first?.source.basis == read.basis)
        #expect(decoded.books.first?.inputs.commandReviews.first == review)
        #expect(
            decoded.books.first?.inputs.analysis.first?.prepared.request.authorization == facts.request.authorization)
        #expect(decoded.books.first?.inputs.drafts.first?.inputLocaleIdentifier == "en_US")
        #expect(decoded.books.first?.inputs.drafts.first?.prepared?.command == prepared.command)
        #expect(decoded.preferences.currency.facts == preferences.currency.facts)
        #expect(decoded.preferences.presentation.deviceAuthenticationEnabled)
        let restored = try LedgerRestore.rebuild(read.ledger, destination: SpaceID())
        let basis = try CalculationReadBasis(
            spaceID: restored.book.spaceID, principal: read.basis.principal, storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: restored.book.spaceID, generation: .initial))
        let archivedOrigin = try #require(decoded.originalSources().first)
        let nextBook = try NativeDataBookSnapshot(
            source: .init(ledger: restored.book, basis: basis),
            connectors: .init(basis: basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(
                    cancelledCommands: [],
                    overview: .fresh(for: FinancialEngineRead(ledger: restored.book, basis: basis)))),
            importedSources: [archivedOrigin])
        let next = try NativeDataArchive(
            capturedAt: now, books: [nextBook], preferences: preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let packed = try NativeDataArchiveCodec.encode(next)
        #expect(try NativeDataArchiveCodec.decode(packed) == next)
        var objectWithHistory = try #require(JSONSerialization.jsonObject(with: packed) as? [String: Any])
        var books = try #require(objectWithHistory["books"] as? [[String: Any]])
        var packedHistory = try #require(books[0]["importedSources"] as? [String: Any])
        let expanded = try #require(packedHistory["expandedBytes"] as? Int)
        let base64 = try #require(packedHistory["data"] as? String)
        #expect(base64.utf8.count < expanded)
        packedHistory["expandedBytes"] = expanded - 1
        books[0]["importedSources"] = packedHistory
        objectWithHistory["books"] = books
        let damaged = try JSONSerialization.data(withJSONObject: objectWithHistory)
        #expect(throws: LedgerPersistenceError.invalidArchive) { try NativeDataArchiveCodec.decode(damaged) }
        #expect(next.books.first?.inputs.commandReviews.isEmpty == true)
        #expect(next.books.first?.importedSources.first?.inputs.commandReviews == [review])
        #expect(next.books.first?.source.ledger.journal.isEmpty == true)
    }

    private func makePreferences(unit: AccountUnit, cutoff: FinancialDate) throws -> NativeDataPersonalPreferences {
        let first = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1234"),
            provenance: .init(source: "Manual", date: cutoff, manualOverride: true))
        let corrected = try ExchangeRateBasis(
            pair: first.pair, rate: ExactDecimal("1.2345"), provenance: first.provenance)
        let defaultUnit = ScopedReference<AccountUnit>(spaceID: unit.metadata.spaceID, id: unit.id)
        return try .init(
            entry: .init(
                mode: .fullForm, defaultUnits: [defaultUnit], revision: .init(2)),
            currency: .init(
                reportingCurrency: .usd,
                facts: [
                    .init(basis: first), .init(basis: corrected, replacesID: first.id),
                ], revision: .init(3)),
            notifications: .init(
                dailyLoggingEnabled: true, time: .init(hour: 18, minute: 45), timeZoneID: "Europe/Paris",
                language: .russian, revision: .init(4)),
            presentation: .init(
                appearance: .init(mode: .dark, palette: .graphite, revision: .init(5)),
                interface: .init(language: .russian, regionCode: "GE", revision: .init(6)),
                deviceAuthenticationEnabled: true))
    }
}

private actor ArchiveBoundaryModel: NativeAnalysisModel {
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled archive boundary"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
    }
}
