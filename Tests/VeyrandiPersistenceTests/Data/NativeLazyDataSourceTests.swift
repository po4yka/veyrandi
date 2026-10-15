import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeLazyDataSourceTests {
    @Test("The shared factory resolves only a selected actual book despite another missing registered ledger")
    func sourceConstructionUsesOnlyTheReviewedScope() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let before = try await fixture.disk.repository.read(spaceID: fixture.space)
        let restore = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registryRead, authority: .selectedBook(before.basis),
            names: ["Synthetic damaged choice"])
        let accepted = try await fixture.registry.restore(restore, at: fixture.instant)
        let damaged = try #require(restore.destinations.first?.book)
        let root = fixture.disk.directory
        try FileManager.default.removeItem(at: damaged.directoryURL(in: root))
        let resolver = try NativeDataSnapshotSourceResolver(books: accepted.registry.books) { descriptor in
            guard FileManager.default.fileExists(atPath: descriptor.ledgerURL(in: root).path) else {
                throw DomainValidationError.conflict
            }
            if descriptor.spaceID == fixture.space {
                return .init(
                    spaceID: fixture.space, repository: fixture.disk.repository, connectors: fixture.connectors,
                    inputs: fixture.inputStores)
            }
            return try fixture.restoredSource(descriptor)
        }
        #expect(try await fixture.registry.read() == accepted.registry)
        let selected = try await resolver.source(spaceID: fixture.space)
        #expect(try await selected.repository.read(spaceID: fixture.space) == before)
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await resolver.source(spaceID: damaged.spaceID)
        }
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { try await resolver.source(spaceID: $0) },
            preferences: fixture.preferenceSources, restoreIntents: fixture.registry,
            deliveryHistory: fixture.deliveryHistory)
        let captured = try await service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        #expect(captured.books.map { $0.source } == [before])
        #expect(captured.books.first?.inputs == fixture.inputs)
        #expect(captured.preferences == fixture.preferences)
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await service.capture(spaceIDs: [damaged.spaceID], at: fixture.instant)
        }
        #expect(try await fixture.registry.read() == accepted.registry)
        #expect(!FileManager.default.fileExists(atPath: damaged.ledgerURL(in: root).path))
    }
}
