import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

struct NativeDataCaptureRoleTests {
    private func capture(role: NativeSpaceRole?) async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let root = FileManager.default.temporaryDirectory.appending(path: "capture-role-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let access = NativeSpaceAccessDisk(root: root)
        if let role {
            try access.save(
                .init(
                    spaceID: fixture.space, role: role, issuedAt: fixture.instant,
                    sharedZone: .init(owner: "owner", name: "synthetic-book")))
        }
        let book = NativeDataSnapshotBookSource(
            spaceID: fixture.space, repository: fixture.disk.repository, connectors: fixture.connectors,
            inputs: fixture.inputStores)
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { _ in book }, preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: fixture.deliveryHistory, access: access)
        _ = try await service.capture(spaceIDs: [fixture.space], at: fixture.instant)
    }

    @Test("Only the owner of a shared book can export it", arguments: [NativeSpaceRole.editor, .viewer])
    func memberCannotExport(role: NativeSpaceRole) async throws {
        await #expect(throws: NativeSpaceAccessError.notAllowed) { try await capture(role: role) }
    }

    @Test("A private book exports as before")
    func privateBookExports() async throws {
        try await capture(role: nil)
    }
}
