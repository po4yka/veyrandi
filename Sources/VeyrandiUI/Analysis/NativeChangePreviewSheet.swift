#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The only way an AI proposal reaches the ledger: the person chooses the rows and activates Apply.
    struct NativeChangePreviewSheet: View {
        let record: NativeAnalysisRecord
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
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
                        row: $row, blocker: blocker(row), result: results?[row.id],
                        locked: applying || results != nil)
                }
                .navigationTitle(Text.shell("Review changes"))
                .toolbarTitleDisplayMode(.inline)
                .safeAreaInset(edge: .bottom) { footer }
            }
            .presentationDetents([.large])
            .interactiveDismissDisabled(applying)
        }

        private var footer: some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { footerButtons }
                VStack(spacing: 8) { footerButtons }
            }
            .padding(16)
            .background(.bar)
        }

        @ViewBuilder private var footerButtons: some View {
            if results != nil {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("native.analysis.preview.done")
            } else {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Cancel").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered).disabled(applying)
                .accessibilityIdentifier("native.analysis.preview.cancel")
                Button(action: apply) {
                    Text.shell("Apply \(included) changes").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).disabled(applying || included == 0)
                .accessibilityIdentifier("native.analysis.preview.apply")
            }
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
                        guard await ledger.commit(command, expectedBasis: basis, at: Date()) else {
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
        let blocker: NativeChangeSkip?
        let result: NativeChangeResult?
        let locked: Bool
        @Environment(NativeLedgerSession.self) private var ledger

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
                outcome
            }
        }

        private func name(_ reference: ScopedReference<VeyrandiCore.Category>?) -> String? {
            reference.flatMap { reference in ledger.book?.catalog.categories.first { $0.id == reference.id }?.name }
        }

        @ViewBuilder private var outcome: some View {
            Group {
                switch result {
                case .saved: Text.shell("Saved")
                case .notSaved: Text.shell("Not saved: the change could not be stored. The record keeps its category.")
                case .unknown: Text.shell("The save could not be confirmed. Check this record.")
                case .notChanged(.excluded): Text.shell("Not changed: excluded by you")
                case .notChanged(.conflict): Text.shell("Not changed: the record changed after this answer")
                case .notChanged(.missing): Text.shell("Not changed: the record is no longer here")
                case nil:
                    switch blocker {
                    case .conflict:
                        Text.shell("The record changed after this answer. Ask again to refresh this change.")
                    case .missing: Text.shell("The record is no longer here.")
                    case .excluded, nil: EmptyView()
                    }
                }
            }
            .font(.footnote)
            .accessibilityIdentifier("\(identifier).result")
        }
    }
#endif
