import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeTemplateLifecycleTests {
    @Test func archiveRetainsIdentityAndRejectsStaleReviewAndNewUse() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("templates.store")
        let store = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let initial = try await store.read(spaceID: fixture.space)
        let value = try EntryTemplate(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant), name: "Blank EUR",
            currency: .eur, candidate: .init(purpose: .expense))
        let created = try await store.commit(
            NativeTemplatePreparation.prepare(
                value, read: initial, deviceID: fixture.device, at: fixture.instant, operationID: UUID()),
            expectedBasis: initial.basis, at: fixture.instant)
        let current = try #require(created.read.ledger.catalog.templates.first)
        let stale = try NativeTemplatePreparation.prepare(
            current, read: created.read, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        let archived = try await change(current, state: .archived, in: created.read, store: store, fixture: fixture)
        await #expect(throws: (any Error).self) {
            try await store.commit(stale, expectedBasis: created.read.basis, at: fixture.instant)
        }
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        #expect(try await reopened.read(spaceID: fixture.space) == archived.read)
        let retained = try #require(archived.read.ledger.catalog.templates.first)
        #expect(retained.id == value.id)
        #expect(retained.currency == .eur && retained.candidate.amount == nil)
        #expect(throws: DomainValidationError.invalidState("unavailable template")) {
            try NativeTemplateUse.draft(retained, in: archived.read.ledger, date: fixture.day, locale: .current)
        }
        let restored = try await change(retained, state: .active, in: archived.read, store: reopened, fixture: fixture)
        let active = try #require(restored.read.ledger.catalog.templates.first)
        let draft = try NativeTemplateUse.draft(active, in: restored.read.ledger, date: fixture.day, locale: .current)
        #expect(draft.amountText.isEmpty && draft.amountCurrency == .eur)
        #expect(restored.read.ledger.events.isEmpty)
    }

    private func change(
        _ value: EntryTemplate, state: LifecycleState, in read: FinancialEngineRead,
        store: SwiftDataLedgerRepository, fixture: NativeLedgerFixture
    ) async throws -> LedgerCommitAcceptance {
        let metadata = try RecordMetadata(
            spaceID: fixture.space, revision: value.metadata.revision,
            createdAt: value.metadata.createdAt, updatedAt: fixture.instant, state: state)
        let changed = try EntryTemplate(
            id: value.id, metadata: metadata, name: value.name, currency: value.currency,
            candidate: value.candidate, details: value.details)
        return try await store.commit(
            NativeTemplatePreparation.prepare(
                changed, read: read, deviceID: fixture.device, at: fixture.instant, operationID: UUID()),
            expectedBasis: read.basis, at: fixture.instant)
    }
}

extension NativeTemplateLifecycleTests {
    @Test("A template or rule can keep an archived category, and cannot take one")
    func archivedCategoryIsNotANewChoice() throws {
        let fixture = try NativeLedgerFixture()
        let archivedState = try RecordMetadata(
            spaceID: fixture.space, createdAt: fixture.instant, updatedAt: fixture.instant, state: .archived)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let category = try VeyrandiCore.Category(metadata: archivedState, name: "Old food", color: .housing)
        let reference = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: category.id)
        let template = try EntryTemplate(
            metadata: metadata, name: "Lunch", currency: .eur,
            candidate: .init(purpose: .expense, category: reference))
        let rule = try ClassificationRule(
            metadata: metadata, rank: 10, conditions: [.purpose(.expense)], action: .init(category: reference))
        func read(_ operations: [LedgerCommandOperation]) throws -> FinancialEngineRead {
            let book = try LedgerBook(spaceID: fixture.space)
                .applying(fixture.command("setup", fixture.setup().operations + operations), at: fixture.instant).book
            return try .init(
                ledger: book,
                basis: .init(
                    spaceID: fixture.space, principal: fixture.owner.id, storeID: UUID(),
                    storeGeneration: book.generation,
                    accessRevision: .init(spaceID: fixture.space, generation: .initial)))
        }
        let fresh = try read([.category(category)])
        #expect(throws: DomainValidationError.invalidValue("template category applicability")) {
            try NativeTemplatePreparation.prepare(
                template, read: fresh, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        }
        #expect(throws: DomainValidationError.invalidValue("rule category state")) {
            try NativeRulePreparation.prepare(
                rule, read: fresh, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        }
        // Records that named the category before it was archived can still be saved with it.
        let kept = try read([.category(category), .template(template), .rule(rule)])
        _ = try NativeTemplatePreparation.prepare(
            template, read: kept, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
        _ = try NativeRulePreparation.prepare(
            rule, read: kept, deviceID: fixture.device, at: fixture.instant, operationID: UUID())
    }
}
