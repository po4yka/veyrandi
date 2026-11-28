#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeChangePreviewSheet: View {
        let record: NativeAnalysisRecord
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePalette) private var palette
        @State private var rows: [NativeChangeRow]
        @State private var results: [String: NativeChangeResult]?
        @State private var applying = false

        init(record: NativeAnalysisRecord, changes: [NativeConversationChange]) {
            self.record = record
            _rows = State(initialValue: changes.map { .init(change: $0) })
        }

        private var included: Int {
            rows.filter { $0.included && blocker($0) == nil }.count
        }

        private func blocker(_ row: NativeChangeRow) -> NativeChangeSkip? {
            ledger.book.flatMap { NativeConversationApply.blocker(of: row.change, book: $0) } ?? nil
        }

        var body: some View {
            NavigationStack {
                List($rows) { $row in
                    NativeChangePreviewRow(
                        row: $row, record: record, blocker: applying || results != nil ? nil : blocker(row),
                        result: results?[row.id],
                        locked: applying || results != nil
                    )
                    .lumenListRow(.init(index: rows.firstIndex { $0.id == row.id } ?? 0, count: rows.count))
                }
                .lumenSheet()
                .navigationTitle(Text.shell("Review changes"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if results == nil {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(applying)
                            .accessibilityIdentifier("native.analysis.preview.cancel")
                        }
                    }
                }
                .safeAreaBar(edge: .bottom) { footer }
            }
            .presentationDetents([.large])
            .interactiveDismissDisabled(applying)
        }

        private var footer: some View {
            Group {
                if results != nil {
                    Button {
                        dismiss()
                    } label: {
                        actionLabel(Text.shell("Done"))
                    }
                    .accessibilityIdentifier("native.analysis.preview.done")
                } else {
                    Button(action: apply) {
                        actionLabel(Text.shell("Apply \(included) changes"))
                    }
                    .disabled(applying || included == 0)
                    .accessibilityIdentifier("native.analysis.preview.apply")
                }
            }
            .lumenPrimaryAction().padding()
        }

        private func actionLabel(_ text: Text) -> some View {
            text.font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                .frame(maxWidth: .infinity, minHeight: 44)
        }

        private func apply() {
            applying = true
            let rows = rows, record = record, device = ledger.deviceID
            Task {
                results = await NativeConversationApply.apply(
                    rows, record: record, deviceID: device, at: Date(),
                    read: {
                        guard let read = ledger.financialRead else { throw NativeAnalysisFailure.accessChanged }
                        return read
                    },
                    commit: { command, basis in
                        guard await ledger.commitOnce(command, expectedBasis: basis, at: Date()) else {
                            throw ledger.failure == .unknownOutcome
                                ? NativeAnalysisFailure.unknownOutcome : NativeAnalysisFailure.accessChanged
                        }
                    })
                applying = false
            }
        }
    }

    private struct NativeChangePreviewRow: View {
        @Binding var row: NativeChangeRow
        let record: NativeAnalysisRecord
        let blocker: NativeChangeSkip?
        let result: NativeChangeResult?
        let locked: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private func accountName(_ name: String) -> String {
            NativeAnalysisAccountPresentation.name(name, hidden: hidden, locale: locale)
        }

        private var identifier: String { "native.analysis.preview.row.\(row.id)" }
        private var event: LedgerEvent? { ledger.book?.events.first { $0.id == row.change.record.id } }

        private var categories: [VeyrandiCore.Category] {
            (ledger.book?.catalog.categories ?? []).filter(\.metadata.state.isActive)
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                if let event { NativeTransactionRow(event: event) }
                Toggle(isOn: $row.included) { Text.shell("Include this change") }
                    .disabled(locked || blocker != nil)
                    .accessibilityIdentifier("\(identifier).include")
                switch row.change.edit {
                case .category: categoryFields
                case .addTags(let tags): tagFields(tags)
                case .account(let source, let target): accountFields(source: source, target: target)
                }
                outcome
            }
        }

        @ViewBuilder private var categoryFields: some View {
            LabeledContent {
                if let before = name(row.change.before) {
                    Text(verbatim: before)
                } else {
                    Text.shell("No category")
                }
            } label: {
                Text.shell("Before")
            }
            Picker(selection: $row.category) {
                Text.shell("No category").tag(ScopedReference<VeyrandiCore.Category>?.none)
                ForEach(categories, id: \.id) { category in
                    Text(verbatim: category.name).tag(
                        ScopedReference<VeyrandiCore.Category>?.some(
                            .init(spaceID: category.metadata.spaceID, id: category.id)))
                }
            } label: {
                Text.shell("After")
            }
            .disabled(locked || !row.included || blocker != nil)
            .accessibilityIdentifier("\(identifier).category")
        }

        @ViewBuilder private func tagFields(_ tags: [NativeConversationTag]) -> some View {
            LabeledContent {
                Text(verbatim: tags.map(\.name).joined(separator: ", ")).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Add tags")
            }
            .accessibilityIdentifier("\(identifier).tags")
        }

        @ViewBuilder private func accountFields(
            source: NativeConversationAccount, target: NativeConversationAccount
        ) -> some View {
            LabeledContent {
                Text(verbatim: accountName(source.name)).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Before")
            }
            LabeledContent {
                Text(verbatim: accountName(target.name)).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("After")
            }
            .accessibilityIdentifier("\(identifier).account")
            if result == nil {
                ForEach(effects, id: \.unit) { effect in
                    LabeledContent {
                        if let change = effect.change {
                            OverviewAmount(money: change, signed: true)
                        } else {
                            Text.shell("No exact balance")
                        }
                    } label: {
                        Text.shell("\(accountName(effect.name)) balance")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("\(identifier).effect.\(effect.unit.id.rawValue)")
                }
            }
        }

        private var effects: [NativeBalanceEffect] {
            guard let book = ledger.book else { return [] }
            do {
                return try NativeConversationApply.balanceEffects(of: row.change, record: record, book: book)
            } catch {
                NativeFailureLog.record("change preview balance effects", error)
                return []
            }
        }

        private func name(_ reference: ScopedReference<VeyrandiCore.Category>?) -> String? {
            reference.flatMap { reference in ledger.book?.catalog.categories.first { $0.id == reference.id }?.name }
        }

        @ViewBuilder private var outcome: some View {
            Group {
                switch result {
                case .saved: Text.shell("Saved")
                case .notSaved: Text.shell("Not saved: the change could not be stored. The record did not change.")
                case .unknown: Text.shell("The save could not be confirmed. Check this record.")
                case .notChanged(.excluded): Text.shell("Not changed: excluded by you")
                case .notChanged(.conflict): Text.shell("Not changed: the record changed after this answer")
                case .notChanged(.missing): Text.shell("Not changed: the record is no longer here")
                case .notChanged(.notApplicable): Text.shell("Not changed: this change does not apply to this record")
                case nil:
                    switch blocker {
                    case .conflict:
                        Text.shell("The record changed after this answer. Ask again to refresh this change.")
                    case .missing: Text.shell("The record is no longer here.")
                    case .notApplicable: Text.shell("This change does not apply to this record.")
                    case .excluded, nil: EmptyView()
                    }
                }
            }
            .font(.footnote)
            .accessibilityIdentifier("\(identifier).result")
        }
    }
#endif
