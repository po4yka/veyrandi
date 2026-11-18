import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeInterfaceSessionTests {
    @Test func acceptedLanguageAndRegionPublishTogether() async {
        let session = NativeInterfaceSession(store: InterfaceTestStore())
        #expect(session.value == nil)
        #expect(await session.apply(language: .russian, regionCode: "GE") == false)
        await session.load()
        #expect(session.hasLoaded)
        #expect(await session.apply(language: .russian, regionCode: "GE"))
        #expect(session.value?.language == .russian)
        #expect(session.value?.regionCode == "GE")
        #expect(session.value?.revision == Revision(1))
    }

    @Test func failureKeepsAcceptedInterfaceAndRetryCanSave() async {
        let store = InterfaceTestStore()
        let session = NativeInterfaceSession(store: store)
        await session.load()
        let original = session.value
        await store.setFailure(true)
        #expect(await session.apply(language: .russian, regionCode: "RU") == false)
        #expect(session.value == original)
        #expect(session.failed)
        await store.setFailure(false)
        #expect(await session.apply(language: .english, regionCode: "US"))
        #expect(session.value?.language == .english)
        #expect(session.value?.regionCode == "US")
        #expect(!session.failed)
    }

    @Test func retryAfterAFailedSaveSavesTheKeptChoice() async {
        let store = InterfaceTestStore()
        let session = NativeInterfaceSession(store: store)
        await session.load()
        await store.setFailure(true)
        #expect(await session.apply(language: .russian, regionCode: "RU") == false)
        await store.setFailure(false)
        await session.retry()
        #expect(session.value?.language == .russian)
        #expect(session.value?.regionCode == "RU")
        #expect(!session.failed)
        // A retry with no refused choice reads the stored settings and saves nothing.
        let requests = await store.requests
        await session.retry()
        #expect(await store.requests == requests)
    }

    @Test func invalidRegionNeverBecomesAStoredChoice() async {
        let store = InterfaceTestStore()
        let session = NativeInterfaceSession(store: store)
        await session.load()
        #expect(await session.apply(language: .russian, regionCode: "EU") == false)
        #expect(await store.requests == 0)
        #expect(session.value?.language == .system)
        #expect(session.failed)
    }
}

private actor InterfaceTestStore: NativeInterfaceStore {
    private var value: NativeInterfacePreferences?
    private var fails = false
    private(set) var requests = 0
    func setFailure(_ value: Bool) { fails = value }
    func read() async throws -> NativeInterfacePreferences { try value ?? .init() }
    func save(
        _ proposed: NativeInterfacePreferences, expectedRevision: Revision
    ) async throws -> NativeInterfacePreferences {
        requests += 1
        guard !fails else { throw DomainValidationError.invalidState("test unavailable storage") }
        let original = try await read()
        guard original.revision == expectedRevision else { throw DomainValidationError.conflict }
        let accepted = try NativeInterfacePreferences(
            language: proposed.language, regionCode: proposed.regionCode, revision: original.revision.advanced())
        value = accepted
        return accepted
    }
}
