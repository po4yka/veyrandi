import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCashBudgetRepositoryTests {
    @Test func categoryEnvelopeAndCorrectedBudgetRemainOneAcceptedOwnerAfterReopen() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("cash-budget.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let setup = try fixture.command(
            "cash", [.account(fixture.source), .unit(fixture.sourceUnit), .opening(fixture.sourceOpening)])
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let cash = try await writer.commit(setup, expectedBasis: initialBasis, at: fixture.instant)
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        input.name = "Food envelope"
        input.category = .named("Groceries")
        input.currency = .eur
        input.cycle = .weeks(1)
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: cash.read, deviceID: fixture.device, at: fixture.instant)
        let saved = try await writer.commit(
            prepared.command, expectedBasis: prepared.expectedBasis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let retained = try await reopened.read(spaceID: fixture.space)
        #expect(retained == saved.read)
        #expect(retained.ledger.planning.budgets == [prepared.source.plan])
        #expect(retained.ledger.planning.targets == [prepared.source.target])
        #expect(retained.ledger.catalog.categories == [prepared.source.category])
        #expect(retained.ledger.planning.allocations.isEmpty)
        #expect(retained.ledger.openings == cash.read.ledger.openings)
        #expect(retained.ledger.events == cash.read.ledger.events)
        var corrected = try NativeCashBudgetInput(editing: prepared.source)
        corrected.name = "Food and groceries"
        let correction = try NativeCashBudgetPreparation.prepare(
            corrected, read: retained, deviceID: fixture.device, at: fixture.instant)
        let changed = try await reopened.commit(
            correction.command, expectedBasis: correction.expectedBasis, at: fixture.instant)
        #expect(changed.read.ledger.planning.budgets.count == 1)
        #expect(changed.read.ledger.planning.targets.count == 1)
        #expect(changed.read.ledger.catalog.categories == retained.ledger.catalog.categories)
        #expect(correction.source.plan.periods.map(\.id) == prepared.source.plan.periods.map(\.id))
        #expect(correction.source.plan.fundingTarget == prepared.source.plan.fundingTarget)
        #expect(correction.source.plan.rules.map(\.id) == prepared.source.plan.rules.map(\.id))
        let once = try await reopened.commit(
            correction.command, expectedBasis: correction.expectedBasis, at: fixture.instant)
        #expect(once.application.replayed)
        #expect(once.read == changed.read)
        #expect(throws: DomainValidationError.conflict) {
            try NativeCashBudgetPreparation.prepare(
                corrected, read: changed.read, deviceID: fixture.device, at: fixture.instant)
        }
        var recategorized = try NativeCashBudgetInput(editing: correction.source)
        recategorized.category = .named("Dining")
        let nextInstant = fixture.instant.addingTimeInterval(60)
        let categoryReview = try NativeCashBudgetPreparation.prepare(
            recategorized, read: changed.read, deviceID: fixture.device, at: nextInstant)
        let categorySaved = try await reopened.commit(
            categoryReview.command, expectedBasis: categoryReview.expectedBasis, at: nextInstant)
        #expect(categorySaved.read.ledger.catalog.categories.count == 2)
        #expect(categorySaved.read.ledger.catalog.categories.contains(prepared.source.category))
        #expect(categoryReview.source.category.id != prepared.source.category.id)
        #expect(categoryReview.source.category.metadata.createdAt == nextInstant)
        #expect(categoryReview.source.plan.fundingTarget == prepared.source.plan.fundingTarget)
        let final = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        #expect(try await final.read(spaceID: fixture.space) == categorySaved.read)
    }
}
