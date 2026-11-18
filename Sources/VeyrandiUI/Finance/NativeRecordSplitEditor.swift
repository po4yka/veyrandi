#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Split purchase: classify exact parts of one expense. The remainder follows each keystroke. While amounts are
    /// hidden, an amount field shows only what the person types into it now, and part notes stay closed.
    struct NativeRecordSplitEditor: View {
        private struct Part: Identifiable {
            let id = UUID()
            var amount = ""
            var category: EntityID<VeyrandiCore.Category>?
            /// Owner decision 2026-11-08: the other account that this part moves money to. It is not spending.
            var transfer: EntityID<AccountUnit>?
            var note = ""
        }
        /// What a part is: spending in a category, or a transfer to another account of the person.
        private enum Use: Hashable {
            case category(EntityID<VeyrandiCore.Category>?)
            case transfer(EntityID<AccountUnit>)
        }
        private enum Field: Hashable { case amount(UUID), note(UUID) }

        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var commit = NativeRecordCommit()
        @State private var parts: [Part]
        @State private var typed: Set<UUID> = []
        @FocusState private var focused: Field?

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
                stackContent
            }
            .interactiveDismissDisabled()
            // A refused save leaves no kept review after the form closes.
            .onDisappear { Task { await commit.release(ledger: ledger) } }
            .onChange(of: focused) { _, _ in typed.removeAll() }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed.removeAll()
            }
        }

        /// The amount, or the masked amount while amounts are hidden.
        private func shown(_ money: Money) -> String {
            hidden
                ? String(HeroFigure.parts(for: .hidden(money.currency), locale: locale).characters)
                : Localizer(locale: locale).money(money)
        }

        /// While amounts are hidden, a field shows only what the person types into it while it has focus.
        /// A binding of a removed part can still be read once, so each closure checks that its part is there.
        private func amountBinding(_ index: Int) -> Binding<String> {
            let id = parts[index].id
            return Binding(
                get: {
                    guard parts.indices.contains(index), parts[index].id == id else { return "" }
                    return !hidden || (focused == .amount(id) && typed.contains(id)) ? parts[index].amount : ""
                },
                set: { value in
                    guard parts.indices.contains(index), parts[index].id == id else { return }
                    guard !hidden || focused == .amount(id) else { return }
                    typed.insert(id)
                    parts[index].amount = value
                })
        }

        @ViewBuilder private var stackContent: some View {
            Form {
                // Retry reads the form again, so an edit after a failed save is not replaced by the older input.
                NativeRecordCommitFailure(commit: commit) { confirm() }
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
                        let line = Text.shell("The account total stays at \(shown(total)).")
                        line.accessibilityLabel(hidden ? Text.shell("Amounts are hidden") : line)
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
                        let left = Text.shell("\(shown(remainder)) left")
                        left.monospacedDigit().accessibilityLabel(hidden ? Text.shell("Amounts are hidden") : left)
                    }
                }
            }
            .accessibilityIdentifier("native.record.split.remainder")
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
                        category: part.category.map { .init(spaceID: ledger.spaceID, id: $0) }, note: part.note,
                        transfer: part.transfer.map { .init(spaceID: ledger.spaceID, id: $0) })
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

    extension NativeRecordSplitEditor {
        private func partSection(_ index: Int) -> some View {
            Section {
                TextField(text: amountBinding(index)) { Text.shell("Amount") }
                    .keyboardType(.decimalPad)
                    .focused($focused, equals: .amount(parts[index].id))
                    .monospacedDigit()
                    .accessibilityLabel(Text.shell("Amount, part \(index + 1)"))
                    .accessibilityIdentifier("native.record.split.amount.\(index)")
                Button {
                    useRemainder(index)
                } label: {
                    Text.shell("Use remainder")
                }
                .accessibilityLabel(Text.shell("Use remainder, part \(index + 1)"))
                .accessibilityIdentifier("native.record.split.remainder.\(index)")
                categoryRow(index)
                noteRow(index)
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

        /// At accessibility text sizes, a menu picker cuts a long category name. There the row shows the label and
        /// the name on their own wrapped lines, and the same choices open from a menu. The choices end with the other
        /// accounts in the same currency, for a part that moves money there.
        @ViewBuilder private func categoryRow(_ index: Int) -> some View {
            let picker = Picker(selection: use(index)) {
                Text.shell("Uncategorized").tag(Use.category(nil))
                ForEach(ledger.book?.catalog.activeCategories(for: .expense) ?? [], id: \.id) { value in
                    Text(verbatim: value.name).tag(Use.category(value.id))
                }
                if !destinations.isEmpty {
                    Section {
                        ForEach(destinations, id: \.id) { unit in
                            Text.shell("Transfer to \(accountName(unit))").tag(Use.transfer(unit.id))
                        }
                    }
                }
            } label: {
                Text.shell("Category")
            }
            if textSize.isAccessibilitySize {
                let name = useName(parts[index])
                Menu {
                    picker.pickerStyle(.inline)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Category").foregroundStyle(.primary)
                        name
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityLabel(Text.shell("Category"))
                .accessibilityValue(name)
                .accessibilityIdentifier("native.record.split.category.\(index)")
            } else {
                picker.accessibilityIdentifier("native.record.split.category.\(index)")
            }
        }

        /// Other active accounts in the currency of the record. The account of the record is left out.
        private var destinations: [AccountUnit] {
            guard let movement = event.movements.first, let currency else { return [] }
            return (ledger.book?.units ?? []).filter {
                $0.metadata.state.isActive && $0.currency == currency && $0.id != movement.accountUnit.id
            }
        }

        private func use(_ index: Int) -> Binding<Use> {
            Binding(
                get: {
                    guard parts.indices.contains(index) else { return .category(nil) }
                    return parts[index].transfer.map(Use.transfer) ?? .category(parts[index].category)
                },
                set: { value in
                    guard parts.indices.contains(index) else { return }
                    switch value {
                    case .category(let id): parts[index].category = id; parts[index].transfer = nil
                    case .transfer(let id): parts[index].transfer = id; parts[index].category = nil
                    }
                })
        }

        private func accountName(_ unit: AccountUnit) -> String {
            NativeEntryAccountPresentation.label(
                name: ledger.book?.accounts.first { $0.id == unit.account.id }?.name ?? "", currency: unit.currency,
                hidden: hidden, locale: locale)
        }

        private func useName(_ part: Part) -> Text {
            if let id = part.transfer, let unit = destinations.first(where: { $0.id == id }) {
                Text.shell("Transfer to \(accountName(unit))")
            } else if let name = ledger.book?.catalog.categories.first(where: { $0.id == part.category })?.name {
                Text(verbatim: name)
            } else {
                Text.shell("Uncategorized")
            }
        }

        /// While amounts are hidden, the part note stays closed.
        @ViewBuilder private func noteRow(_ index: Int) -> some View {
            if hidden {
                LabeledContent {
                    Text.shell("Amounts are hidden")
                } label: {
                    Text.shell("Note")
                }
            } else {
                TextField(
                    text: Binding(
                        get: { parts.indices.contains(index) ? parts[index].note : "" },
                        set: { if parts.indices.contains(index) { parts[index].note = $0 } }),
                    axis: .vertical
                ) { Text.shell("Note") }
                    .focused($focused, equals: .note(parts[index].id))
                    .accessibilityLabel(Text.shell("Note, part \(index + 1)"))
                    .accessibilityIdentifier("native.record.split.note.\(index)")
            }
        }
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
            // A refused save leaves no kept review after the form closes.
            .onDisappear { Task { await commit.release(ledger: ledger) } }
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
