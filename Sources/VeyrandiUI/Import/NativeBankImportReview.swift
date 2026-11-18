#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The review step: row counts, the new accounts, every row with its state, and the one import button.
    struct NativeBankImportReview: View {
        @Bindable var session: NativeBankImportSession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        /// The review lists this many rows; the counts and the import cover every row.
        static let shownRows = 300

        var body: some View {
            Form {
                if let preview = session.preview {
                    summary(preview)
                    if !preview.repeats.isEmpty { repeatSection(preview) }
                    commitSection(preview)
                    Section {
                        ForEach(preview.rows.prefix(Self.shownRows)) { row in
                            NativeBankImportRowView(
                                row: row, accountName: accountName(row, preview: preview), hidden: hidden,
                                locale: locale, included: included(row), keepBoth: keepBoth(row))
                        }
                    } header: {
                        Text.shell("Rows")
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { if await session.reviewAgain() { session.step = .map } }
                    } label: {
                        Text.shell("Back")
                    }
                    .disabled(session.submission?.isSubmitting == true)
                    .accessibilityIdentifier("native.import.back")
                }
            }
        }

        private func summary(_ preview: NativeImportPreview) -> some View {
            Section {
                Text.shell("\(preview.readyRows.count) records are ready.")
                if preview.failedCount > 0 { Text.shell("\(preview.failedCount) rows failed.") }
                if preview.duplicateCount > 0 { Text.shell("\(preview.duplicateCount) rows are already imported.") }
                if preview.possibleDuplicateCount > 0 {
                    Text.shell("Possible duplicates: \(preview.possibleDuplicateCount)")
                }
                if preview.skippedCount > 0 { Text.shell("\(preview.skippedCount) rows are skipped.") }
                if !preview.createdAccounts.isEmpty {
                    Text.shell("\(preview.createdAccounts.count) new accounts will be created.")
                }
                if !hidden {
                    ForEach(session.balanceLines) { line in
                        NativeBankImportBalanceText(line: line, phase: .review, locale: locale)
                    }
                }
            }
            .accessibilityIdentifier("native.import.summary")
        }

        /// One tick box for each Repeat proposal. Only a ticked one creates a repeating payment.
        private func repeatSection(_ preview: NativeImportPreview) -> some View {
            Section {
                ForEach(preview.repeats) { plan in
                    Toggle(isOn: repeating(plan)) {
                        Text(verbatim: plan.name)
                        Text.shell(Self.cadence(plan.cadence))
                    }
                    .disabled(session.submission != nil)
                    .accessibilityIdentifier("native.import.repeat.\(plan.row)")
                }
            } header: {
                Text.shell("Repeating payments")
            }
        }

        static func cadence(_ cadence: NativeImportRepeat) -> LocalizedStringKey {
            switch cadence {
            case .daily: "Daily"
            case .weekly: "Weekly"
            case .monthly: "Monthly"
            case .quarterly: "Quarterly"
            case .yearly: "Yearly"
            }
        }

        private func repeating(_ plan: NativeImportRepeatPlan) -> Binding<Bool> {
            Binding(
                get: { session.settings.repeating.contains(plan.row) },
                set: { value in
                    if value {
                        session.settings.repeating.insert(plan.row)
                    } else {
                        session.settings.repeating.remove(plan.row)
                    }
                })
        }

        @ViewBuilder private func commitSection(_ preview: NativeImportPreview) -> some View {
            Section {
                if let submission = session.submission, !submission.saved, let failure = submission.failure {
                    Text.shell(Self.sentence(failure))
                    if failure != .conflict {
                        Button {
                            Task { await session.retry() }
                        } label: {
                            Text.shell("Retry")
                        }
                        .disabled(submission.isSubmitting)
                    }
                } else if session.prepareFailed {
                    Text.shell("The records changed. Go back and review the import again.")
                } else {
                    Button {
                        Task { await session.commit() }
                    } label: {
                        Text.shell("Import \(preview.readyRows.count) records")
                    }
                    .disabled(!preview.canCommit || session.submission != nil || session.isEvaluating)
                    .accessibilityIdentifier("native.import.commit")
                }
            } footer: {
                if hidden {
                    Text.shell("Amounts are hidden")
                }
            }
        }

        static func sentence(_ failure: NativeLedgerSession.Failure) -> LocalizedStringKey {
            switch failure {
            case .conflict: "The records changed. Go back and review the import again."
            case .unknownOutcome: "The import result is not known yet. Try again."
            default: "Could not import. Try again."
            }
        }

        private func included(_ row: NativeImportRow) -> Binding<Bool>? {
            guard row.state == .ready || row.state == .excluded, session.submission == nil else { return nil }
            return Binding(
                get: { !session.settings.excluded.contains(row.id) },
                set: { value in
                    if value {
                        session.settings.excluded.remove(row.id)
                    } else {
                        session.settings.excluded.insert(row.id)
                    }
                })
        }

        private func keepBoth(_ row: NativeImportRow) -> (() -> Void)? {
            guard case .possibleDuplicate = row.state, session.submission == nil else { return nil }
            return { session.settings.keptDuplicates.insert(row.id) }
        }

        private func accountName(_ row: NativeImportRow, preview: NativeImportPreview) -> String {
            switch row.account {
            case .existing(let unit): session.units.first { $0.unit.id == unit.id }?.name ?? ""
            case .planned(let key): preview.accounts.first { $0.key == key }?.name ?? ""
            case nil: ""
            }
        }
    }
#endif
