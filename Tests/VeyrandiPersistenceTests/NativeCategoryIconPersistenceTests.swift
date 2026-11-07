import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A category keeps the icon that the person chose through a relaunch, a rename and a change of order.
struct NativeCategoryIconPersistenceTests {
    @Test func theIconSurvivesRelaunchRenameAndReorder() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "icons.sqlite")
        func open() throws -> SwiftDataLedgerRepository {
            try .init(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        }
        var repository = try open()
        var clock = fixture.instant
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: clock)

        func apply(_ change: NativeCatalogChange) async throws {
            clock = clock.addingTimeInterval(60)
            let read = try await repository.read(spaceID: fixture.space)
            let command = try NativeCatalogPreparation.prepare(
                change, read: read, deviceID: fixture.device, at: clock, operationID: UUID())
            _ = try await repository.commit(command, expectedBasis: read.basis, at: clock)
        }

        let bus = try VeyrandiCore.Category(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: clock), name: "Bus", icon: .bus)
        try await apply(.category(bus))
        repository = try open()
        func stored() async throws -> VeyrandiCore.Category? {
            try await repository.read(spaceID: fixture.space).ledger.catalog.categories.first { $0.id == bus.id }
        }
        #expect(try await stored()?.icon == .bus)

        let current = try #require(try await stored())
        try await apply(
            .category(
                .init(id: bus.id, metadata: current.metadata, name: "City bus", parent: nil, icon: current.icon)))
        #expect(try await stored()?.name == "City bus")
        #expect(try await stored()?.icon == .bus)

        let ids = try await repository.read(spaceID: fixture.space).ledger.catalog.categories.map(\.id)
        try await apply(.categoryOrder(Array(ids.reversed())))
        #expect(try await stored()?.icon == .bus)
    }

    @Test func aCategoryWithNoChoiceUsesTheGenericIcon() throws {
        let category = try VeyrandiCore.Category(
            metadata: RecordMetadata(spaceID: SpaceID()), name: "Other")
        #expect(category.icon == .tag)
    }
}
