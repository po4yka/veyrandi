import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInterfaceStoreTests {
    @Test func languageAndRegionSurviveRealStoreReopen() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "interface.sqlite")
        let writer = try SwiftDataInterfaceStore(storeURL: url)
        let accepted = try await writer.save(.init(language: .russian, regionCode: "GE"), expectedRevision: .initial)
        #expect(accepted.language == .russian)
        #expect(accepted.regionCode == "GE")
        #expect(accepted.revision == Revision(1))
        let reopened = try SwiftDataInterfaceStore(storeURL: url)
        #expect(try await reopened.read() == accepted)
    }

    @Test func weekStartSurvivesRealStoreReopen() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "interface.sqlite")
        let writer = try SwiftDataInterfaceStore(storeURL: url)
        let accepted = try await writer.save(.init(weekStart: .sunday), expectedRevision: .initial)
        #expect(accepted.weekStart == .sunday)
        let reopened = try SwiftDataInterfaceStore(storeURL: url)
        #expect(try await reopened.read().weekStart == .sunday)
    }

    @Test func readOnlyFailureRetainsAcceptedLanguage() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "interface.sqlite")
        let writer = try SwiftDataInterfaceStore(storeURL: url)
        let accepted = try await writer.save(.init(language: .english, regionCode: "US"), expectedRevision: .initial)
        let readOnly = try SwiftDataInterfaceStore(storeURL: url, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await readOnly.save(
                .init(language: .russian, revision: accepted.revision), expectedRevision: accepted.revision)
        }
        #expect(try await writer.read() == accepted)
    }

    @Test func concurrentLanguageChoicesCannotOverwriteOneAnother() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "interface.sqlite")
        let first = try SwiftDataInterfaceStore(storeURL: url), second = try SwiftDataInterfaceStore(storeURL: url)
        async let english = choice(first, language: .english)
        async let russian = choice(second, language: .russian)
        let outcomes = await [english, russian]
        #expect(outcomes.filter { $0 == "accepted" }.count == 1)
        #expect(outcomes.filter { $0 == "conflict" }.count == 1)
        #expect(try await first.read().revision == Revision(1))
    }

    private func choice(_ store: SwiftDataInterfaceStore, language: NativeInterfaceLanguage) async -> String {
        do {
            _ = try await store.save(.init(language: language, regionCode: "GE"), expectedRevision: .initial)
            return "accepted"
        } catch DomainValidationError.conflict { return "conflict" } catch { return "unexpected" }
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
