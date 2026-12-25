#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeRecordReviewAction {
        case trash([ScopedReference<LedgerEvent>])
        case restore(ScopedReference<TrashGroup>)
    }

    @MainActor enum NativeRecordTrash {
        static func atOnce(
            _ record: ScopedReference<LedgerEvent>, at instant: Date, ledger: NativeLedgerSession,
            undo: NativeRecordUndoNotice?
        ) async -> Bool {
            guard !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead else { return false }
            let command: LedgerCommand
            do {
                command = try NativeRecordActions.trash(
                    [record], book: read.ledger, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            } catch {
                return false
            }
            guard trashed(by: command) == [record.id] else { return false }
            guard await ledger.commit(command, expectedBasis: read.basis, at: instant) else {
                if ledger.failure != .unknownOutcome {
                    await ledger.releaseUnsaved(command, expectedBasis: read.basis)
                }
                return false
            }
            undo?.postTrash([record.id], ledger: ledger)
            return true
        }

        static func trashed(by command: LedgerCommand) -> Set<EntityID<LedgerEvent>> {
            command.operations.reduce(into: Set<EntityID<LedgerEvent>>()) { result, operation in
                if case .trashEvents(let values, _) = operation { result.formUnion(values) }
            }
        }
    }

    struct NativeRecordReviewSheet: View {
        let action: NativeRecordReviewAction
        var earlier: NativeLedgerSession.Failure?
        let onAccepted: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeRecordUndoNotice.self) private var undoNotice: NativeRecordUndoNotice?
        @State private var pending: Prepared?
        @State private var preparationFailed = false
        @State private var linkRefused = false
        @State private var submitting = false
        @State private var failure: NativeLedgerSession.Failure?
        @State private var refused: Prepared?
        @State private var operationID = UUID()

        private struct Prepared {
            let command: LedgerCommand
            let basis: CalculationReadBasis
            let instant: Date
            let records: [LedgerEvent]
            let snapshots: [CapitalSnapshot]
        }

        private var single: Bool {
            if case .trash(let records) = action { return records.count == 1 }
            return false
        }

        private var restoring: Bool {
            if case .restore = action {
                return true
            }
            return false
        }

        var body: some View {
            NavigationStack {
                LumenList {
                    Section {
                        if restoring {
                            Text.shell("Restore every record and its linked movements in this group.")
                        } else if single {
                            Text.shell("Move this record and all its linked movements to Trash.")
                        } else {
                            Text.shell("Move the selected records and all their linked movements to Trash.")
                        }
                    }
                    reviewedRecords
                    if linkRefused {
                        Text.shell("This record no longer fits its purchase or deposit. Restore that record first.")
                    } else if preparationFailed {
                        Text.shell("The records changed. Close this review and check the current records.")
                    }
                    if failure == .conflict {
                        Text.shell("The records changed. Close this review and check the current records.")
                    } else if let failure {
                        Text.shell(
                            failure == .unknownOutcome
                                ? "The outcome is unknown. Retry the original operation to check its receipt."
                                : "The records were not changed. Your review is kept. Retry the original operation.")
                    }
                    confirmation

                }
                .lumenSheetTitle(restoring ? "Restore records" : "Move to Trash")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(submitting || failure == .unknownOutcome)
                    }
                }
            }
            .interactiveDismissDisabled(submitting || failure == .unknownOutcome)
            .onDisappear {
                guard let refused, failure != .unknownOutcome else { return }
                Task { await ledger.releaseUnsaved(refused.command, expectedBasis: refused.basis) }
            }
            .task {
                if pending == nil {
                    failure = earlier
                    prepare()
                }
            }
        }

        @ViewBuilder private var reviewedRecords: some View {
            if let pending {
                Section {
                    ForEach(pending.records, id: \.id) { record in
                        NativeTransactionRow(event: record)
                            .accessibilityIdentifier("native.records.review.\(record.id.rawValue.uuidString)")
                    }
                    NativeTrashSnapshots(values: pending.snapshots)
                } header: {
                    Text.shell("Selected records")
                }
            }
        }

        @ViewBuilder private var confirmation: some View {
            if let pending {
                Button(role: restoring ? nil : .destructive) {
                    Task { await accept(pending) }
                } label: {
                    Text.shell(restoring ? "Restore records" : "Move to Trash")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.isSaving || ledger.isLoading)
                .accessibilityIdentifier("native.records.confirm")
            }
        }

        private func accept(_ prepared: Prepared) async {
            guard !submitting, !ledger.isSaving, !ledger.isLoading else { return }
            submitting = true
            defer { submitting = false }
            let accepted = await ledger.commit(
                prepared.command, expectedBasis: prepared.basis, at: prepared.instant)
            if accepted {
                if case .trash(let records) = action { undoNotice?.postTrash(Set(records.map(\.id)), ledger: ledger) }
                dismiss()
                onAccepted()
            } else {
                failure = ledger.failure
                refused = prepared
            }
        }

        private func prepare() {
            guard let read = ledger.financialRead else { preparationFailed = true; return }
            let book = read.ledger
            let instant = ledger.now()
            do {
                let command: LedgerCommand =
                    switch action {
                    case let .trash(records):
                        try NativeRecordActions.trash(
                            records, book: book,
                            deviceID: ledger.deviceID, operationID: operationID,
                            at: instant)
                    case let .restore(group):
                        try NativeRecordActions.restore(
                            group, book: book,
                            deviceID: ledger.deviceID, operationID: operationID,
                            at: instant)
                    }
                let records: [LedgerEvent]
                let snapshots: [CapitalSnapshot]
                switch action {
                case .trash:
                    let ids = NativeRecordTrash.trashed(by: command)
                    snapshots = []
                    records = book.events.filter { ids.contains($0.id) }
                case .restore(let group):
                    let entry = book.trash.first { $0.group.id == group.id }
                    records = entry?.priorEvents ?? []
                    snapshots = entry?.snapshots ?? []
                }
                pending = .init(
                    command: command, basis: read.basis, instant: instant, records: records, snapshots: snapshots)
            } catch {
                linkRefused = [
                    DomainValidationError.invalidState("linked record source"),
                    DomainValidationError.invalidValue("settlement amount"),
                ].contains(error as? DomainValidationError)
                preparationFailed = true
            }
        }
    }
#endif
