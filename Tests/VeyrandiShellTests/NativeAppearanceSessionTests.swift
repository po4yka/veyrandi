import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeAppearanceSessionTests {
    @Test func chosenPalettePublishesOnlyAcceptedRevision() async {
        let session = NativeAppearanceSession(store: AppearanceTestStore())
        #expect(!session.hasLoaded)
        #expect(await session.apply(mode: .dark, palette: .stone) == false)
        await session.load()
        #expect(session.hasLoaded)
        #expect(await session.apply(mode: .dark, palette: .stone))
        #expect(session.value.mode == .dark)
        #expect(session.value.palette == .stone)
        #expect(session.value.revision == Revision(1))
        #expect(!session.isSaving)
    }

    @Test func retryAfterAFailedSaveSavesTheKeptChoice() async {
        let store = AppearanceTestStore()
        let session = NativeAppearanceSession(store: store)
        await session.load()
        await store.setFailure(true)
        #expect(await session.apply(mode: .dark, palette: .sage) == false)
        await store.setFailure(false)
        await session.retry()
        #expect(session.value.mode == .dark)
        #expect(session.value.palette == .sage)
        #expect(!session.failed)
    }

    @Test func failedChoiceKeepsAcceptedRenderingAndCanRetry() async {
        let store = AppearanceTestStore()
        let session = NativeAppearanceSession(store: store)
        await session.load()
        let before = session.value
        await store.setFailure(true)
        #expect(await session.apply(mode: .dark, palette: .sage) == false)
        #expect(session.value == before)
        #expect(session.failed)
        await store.setFailure(false)
        #expect(await session.apply(mode: .light, palette: .graphite))
        #expect(session.value.palette == .graphite)
        #expect(!session.failed)
    }
}

private actor AppearanceTestStore: NativeAppearanceStore {
    private var value = NativeAppearancePreferences()
    private var fails = false
    func setFailure(_ value: Bool) { fails = value }
    func read() async throws -> NativeAppearancePreferences { value }
    func save(
        _ proposed: NativeAppearancePreferences, expectedRevision: Revision
    ) async throws -> NativeAppearancePreferences {
        guard !fails else { throw DomainValidationError.invalidState("test unavailable storage") }
        guard value.revision == expectedRevision else { throw DomainValidationError.conflict }
        value = .init(mode: proposed.mode, palette: proposed.palette, revision: try value.revision.advanced())
        return value
    }
}
