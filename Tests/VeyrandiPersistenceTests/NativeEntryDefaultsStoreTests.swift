import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeEntryDefaultsStoreTests {
    @Test func methodAndScopedUnitSurviveRealStoreReopen() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture()
        let ref = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let url = directory.appending(path: "defaults.store")
        let writer = try SwiftDataEntryDefaultsStore(storeURL: url)
        let before = try await writer.read()
        #expect(before.dateMode == .today)
        #expect(before.defaultUnits.isEmpty)
        let value = try NativeEntryDefaults(defaultUnits: [ref], dateMode: .today, revision: before.revision)
        let accepted = try await writer.save(value, expectedRevision: before.revision)
        let reopened = try SwiftDataEntryDefaultsStore(storeURL: url)
        #expect(try await reopened.read() == accepted)
        #expect(accepted.dateMode == .today)
        #expect(accepted.defaultUnits == [ref])
        let expected = try before.revision.advanced()
        #expect(accepted.revision == expected)
    }
}

extension NativeEntryDefaultsStoreTests {
    @Test func readOnlyFailurePreservesAcceptedPreference() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "defaults.store")
        let writer = try SwiftDataEntryDefaultsStore(storeURL: url)
        let first = try NativeEntryDefaults(dateMode: .today)
        let accepted = try await writer.save(first, expectedRevision: .initial)
        let readOnly = try SwiftDataEntryDefaultsStore(storeURL: url, storageAllowsSave: false)
        let changed = try NativeEntryDefaults(dateMode: .lastUsed, revision: accepted.revision)
        await #expect(throws: (any Error).self) {
            try await readOnly.save(changed, expectedRevision: accepted.revision)
        }
        #expect(try await writer.read() == accepted)
    }

    @Test func staleSnapshotCannotReplaceNewerDefaults() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let writer = try SwiftDataEntryDefaultsStore(storeURL: directory.appending(path: "defaults.store"))
        let original = try await writer.read()
        let accepted = try await writer.save(.init(dateMode: .today), expectedRevision: original.revision)
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.save(.init(dateMode: .lastUsed), expectedRevision: original.revision)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.save(.init(dateMode: .lastUsed), expectedRevision: accepted.revision)
        }
        #expect(try await writer.read() == accepted)
    }

    @Test func concurrentWindowsAcceptExactlyOneChoice() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "defaults.store")
        let first = try SwiftDataEntryDefaultsStore(storeURL: url),
            second = try SwiftDataEntryDefaultsStore(storeURL: url)
        async let left = choice(first, dateMode: .today)
        async let right = choice(second, dateMode: .lastUsed)
        let outcomes = await [left, right]
        #expect(outcomes.filter { $0 == "accepted" }.count == 1)
        #expect(outcomes.filter { $0 == "conflict" }.count == 1)
        let current = try await first.read()
        #expect(current.revision == Revision(1))
        #expect(current.dateMode == .today || current.dateMode == .lastUsed)
    }

    private func choice(_ store: SwiftDataEntryDefaultsStore, dateMode: NativeEntryDateMode) async -> String {
        do {
            _ = try await store.save(.init(dateMode: dateMode), expectedRevision: .initial)
            return "accepted"
        } catch DomainValidationError.conflict { return "conflict" } catch { return String(describing: error) }
    }
}

extension NativeEntryDefaultsStoreTests {
    @Test func everyEntryPreferenceSurvivesTheStore() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = try SwiftDataEntryDefaultsStore(storeURL: directory.appending(path: "defaults.store"))
        let category = ScopedReference<VeyrandiCore.Category>(spaceID: SpaceID(), id: .init())
        let value = try NativeEntryDefaults(
            defaultCategories: [category], dateMode: .lastUsed, keypad: .calculator,
            arithmetic: true, hiddenFields: [.tags, .location])
        let accepted = try await store.save(value, expectedRevision: .initial)
        let read = try await store.read()
        #expect(read == accepted)
        #expect(read.defaultCategories == [category] && read.dateMode == .lastUsed && read.keypad == .calculator)
        #expect(read.arithmetic && read.hiddenFields == [.tags, .location])
    }
}
