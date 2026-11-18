import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeScopedEntrySettingsTests {
    @Test func independentPagesRetainOtherScopesAndSaveOnNewestPreferences() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("preferences.store")
        let store = try SwiftDataEntryDefaultsStore(storeURL: url)
        let first = try book(), second = try book()
        let firstUnit = ScopedReference<AccountUnit>(spaceID: first.spaceID, id: first.units[0].id)
        let secondUnit = ScopedReference<AccountUnit>(spaceID: second.spaceID, id: second.units[0].id)
        _ = try await store.save(.init(mode: .fullForm, defaultUnits: [secondUnit]), expectedRevision: .initial)
        let accountPage = NativeEntrySettingsSession(store: store)
        let modePage = NativeEntrySettingsSession(store: store)
        await accountPage.load(); await modePage.load()
        #expect(await accountPage.selectAccount(firstUnit, in: first))
        #expect(try await store.read().mode == .fullForm)
        #expect(Set(try await store.read().defaultUnits) == [firstUnit, secondUnit])
        // The mode page read the preferences before the account page saved. Its own change still saves, on the
        // newest preferences, and keeps the account that the other page chose.
        #expect(await modePage.applyMode(.amountFirst))
        #expect(!modePage.failed)
        #expect(Set(try await store.read().defaultUnits) == [firstUnit, secondUnit])
        #expect(await accountPage.selectAccount(nil, in: first))
        #expect(try await store.read().mode == .amountFirst)
        let reopened = try SwiftDataEntryDefaultsStore(storeURL: url)
        let final = try await reopened.read()
        #expect(final.mode == .amountFirst)
        #expect(final.defaultUnits == [secondUnit])
        #expect(first.events.isEmpty && second.events.isEmpty)
    }

    private func book() throws -> LedgerBook {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Cash", type: .cash)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        return try LedgerBook(spaceID: space, accounts: [account], units: [unit])
    }
}
