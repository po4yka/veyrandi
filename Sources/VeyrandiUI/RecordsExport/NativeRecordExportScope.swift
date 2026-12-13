#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor
    struct NativeRecordExportScope: DynamicProperty {
        @Environment(\.nativeDataExportSession) private var session
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        var request: NativeRecordExport? {
            guard let session, let basis = ledger.financialRead?.basis, !shell.amountsHidden,
                sharing?.access?.allows(.export, at: ledger.now()) != false
            else { return nil }
            let ledger = ledger, shell = shell
            typealias CurrentRead = @MainActor @Sendable () async throws -> FinancialEngineRead
            let current: CurrentRead = { [weak session, weak ledger, weak shell] in
                guard let session, let ledger, let shell, session.canDisclose, !shell.amountsHidden else {
                    throw NativeSpaceAccessError.accessUnknown
                }
                let read = try await ledger.exportRead()
                let current = try await session.registry.read()
                guard current.selectedSpaceID == basis.spaceID, current.basis.principal == basis.principal,
                    current.books.contains(where: { $0.spaceID == basis.spaceID && $0.storeID == basis.storeID }),
                    session.canDisclose, !shell.amountsHidden
                else { throw NativeSpaceAccessError.accessUnknown }
                return read
            }
            return NativeRecordExport(basis: basis, access: session.access, now: ledger.now, current: current)
        }
    }
#endif
