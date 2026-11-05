#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Split purchase: classify exact parts of one expense. The remainder follows each keystroke.
    struct NativeRecordSplitEditor: View {
        private struct Part: Identifiable {
            let id = UUID()
            var amount = ""
            var category: EntityID<VeyrandiCore.Category>?
        }

        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var commit = NativeRecordCommit()
        @State private var parts: [Part]
        @FocusState private var focused: UUID?

        init(event: LedgerEvent) {
            self.event = event
            _parts = State(initialValue: [Part(category: event.content.classifications.first?.category?.id), Part()])
        }

        private var currency: Currency? { event.components.first?.amount.currency }
        private var amounts: [Money?] {
            parts.map { part in
                currency.flatMap { try? LocalizedMoneyInput.parse(part.amount, currency: $0, locale: locale) }
            }
        }
        private var remainder: Money? {
            try? NativeRecordSplit.remainder(of: event, amounts: amounts.compactMap(\.self))
        }
        private var complete: Bool {
            remainder?.isZero == true && amounts.allSatisfy { $0?.isPositive == true }
        }

        var body: some View {
            NavigationStack {
                Form {
                    NativeRecordCommitFailure(commit: commit) { Task { await finish(commit.retry(ledger: ledger)) } }
                    Section {
                        NativeTransactionRow(event: event)
                    } header: {
                        Text.shell("Original")
                    }
                    ForEach(Array(parts.enumerated()), id: \.element.id) { index, _ in partSection(index) }
                    Section {
                        if parts.count < NativeRecordSplit.maximumParts {
                            Button {
                                parts.append(Part())
                            } label: {
                                Text.shell("Add part")
                            }
                            .accessibilityIdentifier("native.record.split.add")
                        }
                        remainderLine
                    } footer: {
                        if let total = event.components.first?.amount {
                            Text.shell("The account total stays at \(Localizer(locale: locale).money(total)).")
                        }
                    }
                    if commit.rejected {
                        Text.shell("The records changed. Close this review and check the current records.")
                    }
                }
                .navigationTitle(Text.shell("Split purchase"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(commit.saving || commit.failure == .unknownOutcome)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            confirm()
                        } label: {
                            Text.shell("Confirm split")
                        }
                        .disabled(!complete || commit.saving)
                        .accessibilityIdentifier("native.record.split.confirm")
                    }
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button {
                            focused = nil
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
            }
            .interactiveDismissDisabled()
        }

        @ViewBuilder private var remainderLine: some View {
            Group {
                if let remainder {
                    if remainder.isZero {
                        Label {
                            Text.shell("Fully split").fontWeight(.semibold)
                        } icon: {
                            Image(systemName: "checkmark")
                        }
                    } else {
                        Text.shell("\(Localizer(locale: locale).money(remainder)) left")
                            .monospacedDigit()
                    }
                }
            }
            .accessibilityIdentifier("native.record.split.remainder")
        }

        private func partSection(_ index: Int) -> some View {
            Section {
                TextField(text: $parts[index].amount) { Text.shell("Amount") }
                    .keyboardType(.decimalPad)
                    .focused($focused, equals: parts[index].id)
                    .monospacedDigit()
                    .accessibilityIdentifier("native.record.split.amount.\(index)")
                Button {
                    useRemainder(index)
                } label: {
                    Text.shell("Use remainder")
                }
                .accessibilityLabel(Text.shell("Use remainder, part \(index + 1)"))
                .accessibilityIdentifier("native.record.split.remainder.\(index)")
                Picker(selection: $parts[index].category) {
                    Text.shell("Uncategorized").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(ledger.book?.catalog.activeCategories(for: .expense) ?? [], id: \.id) { value in
                        Text(verbatim: value.name).tag(Optional(value.id))
                    }
                } label: {
                    Text.shell("Category")
                }
                .accessibilityIdentifier("native.record.split.category.\(index)")
                if parts.count > 2 {
                    Button(role: .destructive) {
                        parts.remove(at: index)
                    } label: {
                        Text.shell("Remove part")
                    }
                    .accessibilityLabel(Text.shell("Remove part \(index + 1)"))
                }
            } header: {
                Text.shell("Part \(index + 1)")
            }
        }

        /// Adds what is left of the record to this part.
        private func useRemainder(_ index: Int) {
            let others = amounts.enumerated().filter { $0.offset != index }.compactMap(\.element)
            guard let left = try? NativeRecordSplit.remainder(of: event, amounts: others), left.isPositive else {
                parts[index].amount = ""
                return
            }
            parts[index].amount = NativeOverviewInputText.number(left.amount, locale: locale)
        }

        private func confirm() {
            let chosen = zip(parts, amounts).compactMap { part, amount in
                amount.map { amount in
                    NativeRecordSplitPart(
                        amount: amount,
                        category: part.category.map { .init(spaceID: ledger.spaceID, id: $0) })
                }
            }
            Task {
                await finish(
                    commit.submit(ledger: ledger) { read, instant, id in
                        guard let current = read.ledger.events.first(where: { $0.id == event.id }) else {
                            throw DomainValidationError.conflict
                        }
                        return try NativeRecordSplit.prepare(
                            current, parts: chosen, book: read.ledger, deviceID: ledger.deviceID, operationID: id,
                            at: instant)
                    })
            }
        }

        private func finish(_ accepted: Bool) { if accepted { dismiss() } }
    }

    /// Undo split previews the classification change and restores the source once.
    struct NativeRecordUndoSplitSheet: View {
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var commit = NativeRecordCommit()

        var body: some View {
            NavigationStack {
                List {
                    NativeRecordCommitFailure(commit: commit) { Task { await finish(commit.retry(ledger: ledger)) } }
                    Section {
                        NativeTransactionRow(event: event)
                        Text.shell("The original returns as it was.")
                    }
                    if commit.rejected {
                        Text.shell("The records changed. Close this review and check the current records.")
                    }
                    Button(role: .destructive) {
                        undo()
                    } label: {
                        Text.shell("Undo split")
                    }
                    .disabled(commit.saving)
                    .accessibilityIdentifier("native.record.split.undoConfirm")
                }
                .navigationTitle(Text.shell("Undo split"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(commit.saving || commit.failure == .unknownOutcome)
                    }
                }
            }
            .interactiveDismissDisabled(commit.saving || commit.failure == .unknownOutcome)
        }

        private func undo() {
            Task {
                await finish(
                    commit.submit(ledger: ledger) { read, instant, id in
                        guard let current = read.ledger.events.first(where: { $0.id == event.id }) else {
                            throw DomainValidationError.conflict
                        }
                        return try NativeRecordSplit.undo(
                            current, book: read.ledger, deviceID: ledger.deviceID, operationID: id, at: instant)
                    })
            }
        }

        private func finish(_ accepted: Bool) { if accepted { dismiss() } }
    }
#endif
