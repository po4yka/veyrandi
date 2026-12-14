import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeOverviewArchiveTests {
    @Test func fullCaptureAndCodecKeepActualOverviewInputs() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let accepted = try await seed(fixture)
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        #expect(archive.books.first?.inputs.overview == accepted)
        let decoded = try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(archive))
        #expect(decoded.books.first?.inputs.overview == accepted)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.space) == source)
    }

    @Test func restoreRebindsOverviewAndLinksIntoTheNewBook() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let accepted = try await seed(fixture)
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let captured = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let book = try #require(captured.books.first)
        let inputs = NativeDataRetainedInputs(
            drafts: book.inputs.drafts, analysis: book.inputs.analysis, commandReviews: book.inputs.commandReviews,
            planningDrafts: book.inputs.planningDrafts,
            local: .init(cancelledCommands: book.inputs.cancelledCommands, overview: accepted))
        let snapshot = try NativeDataBookSnapshot(source: source, connectors: book.connectors, inputs: inputs)
        let archive = try NativeDataArchive(
            capturedAt: captured.capturedAt, books: [snapshot], preferences: captured.preferences,
            evidence: .init(protectedRestores: captured.protectedRestores, deliveryHistory: captured.deliveryHistory))
        let review = try await NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registry.read(), authority: .selectedBook(source.basis),
            names: ["Restored synthetic overview"])
        let result = try await fixture.registry.restore(review, at: Date())
        let destination = try #require(result.receipt.destinations.first?.book)
        let restoredSource = try fixture.restoredSource(destination)
        let restoredRead = try await restoredSource.repository.read(spaceID: destination.spaceID)
        let restored = try await restoredSource.inputs.local.overview.read(
            scope: .init(
                ownerID: restoredRead.basis.principal, spaceID: destination.spaceID))
        #expect(restored.blocks == accepted.blocks)
        #expect(restored.cashFlowMode == accepted.cashFlowMode)
        #expect(restored.workInsight == accepted.workInsight)
        #expect(restored.trips.first?.definition == accepted.trips.first?.definition)
        #expect(restored.trips.first?.linkedEventIDs == Set(restoredRead.ledger.events.map { $0.id.rawValue }))
        #expect(restored.trips.first?.linkedEventIDs != accepted.trips.first?.linkedEventIDs)
        let restoredTrip = try #require(restored.trips.first)
        #expect(restoredTrip.extras.travelCurrency == .usd)
        #expect(
            restoredTrip.extras.sharing.payers
                == Dictionary(
                    uniqueKeysWithValues: restoredTrip.linkedEventIDs.map { ($0, 1) }))
        #expect(restored.scope.spaceID != source.basis.spaceID)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.space) == source)
    }

    @Test func deletedBookRetiresOverviewAndCannotBeRecreatedByAMountedStore() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let accepted = try await seed(fixture)
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let overview = fixture.inputStores.local.overview
        let url = fixture.disk.directory.appending(path: "overview.sqlite")
        #expect(FileManager.default.fileExists(atPath: url.path))
        let review = try await fixture.registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        let result = try await fixture.registry.delete(review, at: Date())
        #expect(result.cleanup == .complete)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await overview.read(scope: accepted.scope)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await overview.save(accepted, expectedRevision: accepted.revision)
        }
        let reopened = try SwiftDataOverviewStore(storeURL: url)
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await reopened.read(scope: accepted.scope)
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    private func seed(_ fixture: NativeCaptureFixture) async throws -> NativeOverviewState {
        let before = try await fixture.disk.repository.read(spaceID: fixture.space)
        let day = fixture.disk.request.cutoff
        var draft = NativeEntryDraft(spaceID: fixture.space, date: day)
        draft.source = .init(spaceID: fixture.space, id: try #require(before.ledger.units.first).id)
        let command = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("12.50", currency: .eur)), read: before,
            deviceID: UUID(), instant: Date())
        _ = try await fixture.disk.repository.commit(command.command, expectedBasis: before.basis, at: Date())
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let period = try FinancialDateRange(start: day, end: day.adding(days: 3))
        let trip = try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic capture trip", kind: .trip, dates: period, budget: Money("500", currency: .eur)),
            linkedEventIDs: [draft.eventID.rawValue],
            extras: .init(
                travelCurrency: .usd,
                sharing: .init(members: ["You", "Ana"], payers: [draft.eventID.rawValue: 1])))
        try trip.requireValidLinks(in: source, scope: .init(ownerID: source.basis.principal, spaceID: fixture.space))
        let work = try NativeOverviewWorkInsight(
            cost: .price(name: "Synthetic capture laptop", amount: Money("100", currency: .eur)),
            earnings: .entered(netPay: Money("1000", currency: .eur), paidHours: ExactDecimal("160")), period: period)
        let proposed = try NativeOverviewState(
            scope: .init(ownerID: source.basis.principal, spaceID: fixture.space),
            blocks: [.init(kind: .accounts), .init(kind: .week, hidden: true)],
            cashFlowMode: .flow, trips: [trip], workInsight: work)
        return try await fixture.inputStores.local.overview.save(proposed, expectedRevision: .initial)
    }
}
