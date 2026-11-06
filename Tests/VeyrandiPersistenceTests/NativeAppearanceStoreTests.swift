import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAppearanceStoreTests {
    @Test func hapticsChoiceSurvivesRealStoreReopen() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "appearance.sqlite")
        let writer = try SwiftDataAppearanceStore(storeURL: url)
        #expect(try await writer.read().haptics)
        _ = try await writer.save(.init(haptics: false), expectedRevision: .initial)
        let reopened = try SwiftDataAppearanceStore(storeURL: url)
        #expect(try await reopened.read().haptics == false)
    }

    @Test func acceptedAppearanceSurvivesStoreReopen() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "appearance.sqlite")
        let writer = try SwiftDataAppearanceStore(storeURL: url)
        let before = try await writer.read()
        #expect(before.mode == .system)
        #expect(before.palette == .slate)
        let accepted = try await writer.save(.init(mode: .dark, palette: .stone), expectedRevision: before.revision)
        #expect(accepted.mode == .dark)
        #expect(accepted.palette == .stone)
        #expect(accepted.revision == Revision(1))
        let reopened = try SwiftDataAppearanceStore(storeURL: url)
        #expect(try await reopened.read() == accepted)
    }

    @Test func readOnlyWriteFailureRetainsAcceptedAppearance() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "appearance.sqlite")
        let writer = try SwiftDataAppearanceStore(storeURL: url)
        let accepted = try await writer.save(.init(mode: .light, palette: .sage), expectedRevision: .initial)
        let readOnly = try SwiftDataAppearanceStore(storeURL: url, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await readOnly.save(
                .init(mode: .dark, revision: accepted.revision), expectedRevision: accepted.revision)
        }
        #expect(try await writer.read() == accepted)
    }

    @Test func concurrentChoicesAcceptOneAndRejectStaleRevision() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "appearance.sqlite")
        let first = try SwiftDataAppearanceStore(storeURL: url), second = try SwiftDataAppearanceStore(storeURL: url)
        async let left = choice(first, mode: .light)
        async let right = choice(second, mode: .dark)
        let outcomes = await [left, right]
        #expect(outcomes.filter { $0 == "accepted" }.count == 1)
        #expect(outcomes.filter { $0 == "conflict" }.count == 1)
        #expect(try await first.read().revision == Revision(1))
    }

    private func choice(_ store: SwiftDataAppearanceStore, mode: NativeAppearanceMode) async -> String {
        do {
            _ = try await store.save(.init(mode: mode), expectedRevision: .initial); return "accepted"
        } catch DomainValidationError.conflict { return "conflict" } catch { return "unexpected" }
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
