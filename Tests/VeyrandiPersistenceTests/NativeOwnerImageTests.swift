import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A holding and a goal may have one optional image. The file stays in the encrypted attachment store, the owner
/// names it, and backups carry it with its owner.
struct NativeOwnerImageTests {
    private let body = Data("synthetic holding photo".utf8)

    private func store(_ space: SpaceID) throws -> (SwiftDataAttachmentStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-image-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: NativeLocalBookStore.attachments.rawValue)
        return (try SwiftDataAttachmentStore(storeURL: url, spaceID: space), folder)
    }

    private func image(
        _ owner: NativeAttachmentOwner, _ attachment: EntityID<VeyrandiCore.Attachment>?,
        _ fixture: NativeLedgerFixture,
        _ book: LedgerBook, after seconds: TimeInterval = 60
    ) throws -> LedgerBook {
        let prepared = try NativeOwnerImagePreparation.prepare(
            owner: owner, image: attachment, read: fixture.read(book), deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant.addingTimeInterval(seconds))
        return try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(seconds)).book
    }

    @Test func aHoldingImageStaysThroughATradeTheArchiveAndARestore() async throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let position = read.ledger.capital.holdings[0].position.id
        let (store, folder) = try store(fixture.space)
        defer { try? FileManager.default.removeItem(at: folder) }
        let added = try await store.add(
            body, contentType: NativeAttachmentContent.jpeg, to: .holding(position), at: fixture.instant)
        #expect(try await store.attachments(for: .holding(position)).map(\.id) == [added.id])

        // A split before the image, so the image change must keep the later holding records.
        let split = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")))
        let split2 = try read.ledger.applying(split.command, at: fixture.instant).book
        let actioned = try image(.holding(position), added.id, fixture, split2)
        #expect(actioned.capital.holdings[0].position.image?.id == added.id)
        #expect(actioned.capital.holdings[0].records == split2.capital.holdings[0].records)
        #expect(try actioned.balances(asOf: fixture.day) == split2.balances(asOf: fixture.day))
        #expect(actioned.attachableOwners.contains(.holding(position)))
        // A later trade keeps the image.
        let review = try InvestmentTradeFixture.review(
            fixture, read: fixture.read(actioned), side: .buy, quantity: "1", gross: "10", fee: "1")
        let traded = try actioned.applying(
            fixture.command(
                "trade", [.reviewedInvestmentTrade(review)],
                identity: .init(
                    payloadDigest: "trade",
                    expectedRevisions: [
                        .init(
                            target: .assetPosition(.init(spaceID: fixture.space, id: position)),
                            revision: review.source.position.metadata.revision)
                    ]), detailed: true),
            at: fixture.instant.addingTimeInterval(90)
        ).book
        #expect(traded.capital.holdings[0].position.image?.id == added.id)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(actioned), spaceID: fixture.space) == actioned)
        let restored = try LedgerRestore.rebuild(actioned, destination: SpaceID())
        let moved = try #require(restored.book.capital.holdings.first?.position)
        #expect(
            moved.image?.id
                == (try restored.reference(
                    for: ScopedReference<VeyrandiCore.Attachment>(
                        spaceID: fixture.space, id: added.id)
                ).id))

        let archived = try await store.archivedAttachments(of: actioned.attachableOwners, includingContent: true)
        #expect(archived.map(\.attachment.id) == [added.id])
        let back = try archived[0].restoring(from: fixture.space, using: restored)
        #expect(back.attachment.owner == .holding(moved.id))
        #expect(back.attachment.id == moved.image?.id)

        let cleared = try image(.holding(position), nil, fixture, actioned, after: 120)
        #expect(cleared.capital.holdings[0].position.image == nil)
    }

    @Test func aGoalImageStaysWhenTheGoalIsEdited() async throws {
        let fixture = try NativeLedgerFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeGoalInput(spaceID: fixture.space)
        input.name = "Trip"; input.currency = .eur
        let created = try NativeGoalPreparation.prepare(
            input, amount: Money("300", currency: .eur), read: fixture.read(setup), deviceID: fixture.device,
            at: fixture.instant)
        let book = try setup.applying(created.command, at: fixture.instant).book
        let goal = try #require(book.planning.goals.first)
        let attachment = EntityID<VeyrandiCore.Attachment>()
        let pictured = try image(.goal(goal.id), attachment, fixture, book)
        #expect(pictured.planning.goals[0].image?.id == attachment)
        #expect(pictured.attachableOwners.contains(.goal(goal.id)))

        let source = try NativeGoalSource(goal: pictured.planning.goals[0], target: pictured.planning.targets[0])
        var edit = try NativeGoalInput(editing: source)
        edit.name = "Longer trip"
        let edited = try NativeGoalPreparation.prepare(
            edit, amount: Money("300", currency: .eur), read: fixture.read(pictured), deviceID: fixture.device,
            at: fixture.instant.addingTimeInterval(120))
        let after = try pictured.applying(edited.command, at: fixture.instant.addingTimeInterval(120)).book
        #expect(after.planning.goals[0].image?.id == attachment)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(after), spaceID: fixture.space) == after)
    }

    @Test func anImageOfAMissingOwnerOrTheSameImageIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let position = read.ledger.capital.holdings[0].position.id
        #expect(throws: DomainValidationError.self) {
            try image(.holding(EntityID()), EntityID(), fixture, read.ledger)
        }
        #expect(throws: DomainValidationError.self) {
            try image(.event(EntityID()), EntityID(), fixture, read.ledger)
        }
        #expect(throws: DomainValidationError.self) { try image(.holding(position), nil, fixture, read.ledger) }
    }
}
