#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    #Preview("Shell") {
        let spaceID = SpaceID()
        let state = ShellState(
            space: ShellSpace.personal(locale: .init(identifier: "en_US")),
            now: Date(timeIntervalSince1970: 1_798_761_600))
        AppShell(
            state: state,
            ledger: NativeLedgerSession(
                repository: SetupPreviewRepository(), draftStore: SetupPreviewRepository(),
                entryDefaultsStore: SetupPreviewRepository(), reviewStore: SetupPreviewReviews(),
                planningDraftStore: SetupPreviewPlanningDrafts(), executor: SetupPreviewExecutor(),
                spaceID: spaceID, deviceID: UUID(), now: { Date(timeIntervalSince1970: 1_798_761_600) })
        )
        .privacyCover(state: state)
    }

    #Preview("Settings with amounts hidden") {
        let spaceID = SpaceID()
        let state = ShellState(
            space: ShellSpace.personal(locale: .init(identifier: "en_US")),
            now: Date(timeIntervalSince1970: 1_798_761_600))
        state.setAmountsHidden(true)
        return SheetScaffold { SettingsSheet() }
            .shellEnvironment(state)
            .environment(
                NativeLedgerSession(
                    repository: SetupPreviewRepository(), draftStore: SetupPreviewRepository(),
                    entryDefaultsStore: SetupPreviewRepository(), reviewStore: SetupPreviewReviews(),
                    planningDraftStore: SetupPreviewPlanningDrafts(), executor: SetupPreviewExecutor(),
                    spaceID: spaceID, deviceID: UUID(), now: { Date(timeIntervalSince1970: 1_798_761_600) }))
    }

    #Preview("Privacy cover") {
        PrivacyCover()
    }

    private actor SetupPreviewRepository: LedgerRepository, NativeEntryDraftStore, NativeEntryDefaultsStore {
        private let storeID = UUID()
        private let ownerID = EntityID<LocalIdentity>()
        func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
            try .init(
                ledger: LedgerBook(spaceID: spaceID),
                basis: .init(
                    spaceID: spaceID, principal: ownerID, storeID: storeID, storeGeneration: .initial,
                    accessRevision: .init(spaceID: spaceID, generation: .initial)))
        }

        func commit(
            _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
        ) async throws -> LedgerCommitAcceptance {
            throw DomainValidationError.invalidState("read-only preview")
        }

        func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] { [] }
        func save(_ draft: NativeEntryDraft) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }
        func remove(id: UUID, spaceID: SpaceID) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }

        func read() async throws -> NativeEntryDefaults { try .init() }

        func save(_ value: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults {
            throw DomainValidationError.invalidState("read-only preview")
        }
    }
    private actor SetupPreviewPlanningDrafts: NativePlanningDraftStore {
        func read(spaceID: SpaceID) async throws -> [NativePlanningDraft] { [] }
        func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
            throw DomainValidationError.invalidState("read-only preview")
        }
        func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }
    }
    private actor SetupPreviewReviews: NativeLedgerCommandReviewStore {
        func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand] { [] }
        func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand? { nil }
        func retain(_ review: NativeReviewedLedgerCommand) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }
        func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws {
            throw DomainValidationError.invalidState("read-only preview")
        }
    }
#endif

#if os(iOS)
    private actor SetupPreviewExecutor: NativeReviewedCommandExecutor {
        func execute(_ review: NativeReviewedLedgerCommand, at instant: Date) async throws -> LedgerCommitAcceptance {
            throw DomainValidationError.invalidState("read-only preview")
        }
        func abandon(
            operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
        ) async throws -> NativeReviewedCommandAbandonment {
            throw DomainValidationError.invalidState("read-only preview")
        }
    }
#endif
