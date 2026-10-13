#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    #Preview("Shell") {
        let spaceID = SpaceID()
        let state = ShellState(space: ShellSpace(name: "Personal"))
        AppShell(
            state: state,
            ledger: NativeLedgerSession(
                repository: SetupPreviewRepository(), draftStore: SetupPreviewRepository(),
                spaceID: spaceID, deviceID: UUID())
        )
        .privacyCover(state: state)
    }

    #Preview("Settings with amounts hidden") {
        let state = ShellState(space: ShellSpace(name: "Personal"))
        state.setAmountsHidden(true)
        return SheetScaffold { SettingsSheet() }
            .shellEnvironment(state)
    }

    #Preview("Privacy cover") {
        PrivacyCover()
    }

    /// A read-only fresh preview. It is never composed into the application.
    private actor SetupPreviewRepository: LedgerRepository, NativeEntryDraftStore {
        func read(spaceID: SpaceID) async throws -> LedgerBook { try LedgerBook(spaceID: spaceID) }

        func commit(
            _ command: LedgerCommand, expectedGeneration: Revision, at instant: Date
        ) async throws -> LedgerCommandApplication {
            throw DomainValidationError.invalidState("read-only preview")
        }

        func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] { [] }
        func save(_ draft: NativeEntryDraft) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }
        func remove(id: UUID, spaceID: SpaceID) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }
    }
#endif
