#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRecordSplitEditor: View {
        private struct Part: Identifiable {
            let id = UUID()
            var amount = ""
            var category: EntityID<VeyrandiCore.Category>?
            var transfer: EntityID<AccountUnit>?
            var note = ""
        }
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
                currency.flatMap { LocalizedMoneyInput.money(part.amount, currency: $0, locale: locale) }
            }
        }
        private var remainder: Money? {
            NativeRecordSplit.remainderIfAvailable(of: event, amounts: amounts.compactMap(\.self))
        }
        private var complete: Bool {
            remainder?.isZero == true && amounts.allSatisfy { $0?.isPositive == true }
        }

        var body: some View {
            NavigationStack {
                stackContent
            }
            .interactiveDismissDisabled()
            .onDisappear { Task { await commit.release(ledger: ledger) } }
            .onChange(of: focused) { previous, current in
                typed.removeAll()
                if current == nil, case .amount(let id) = previous { fillOtherPart(after: id) }
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed.removeAll()
            }
        }

        private func shown(_ money: Money) -> String {
            hidden
                ? String(HeroFigure.parts(for: .hidden(money.currency), locale: locale).characters)
                : Localizer(locale: locale).money(money)
        }

        private func partIndex(_ id: UUID) -> Int? { parts.firstIndex { $0.id == id } }

        private func amountBinding(_ id: UUID) -> Binding<String> {
            Binding(
                get: {
                    guard let index = partIndex(id) else { return "" }
                    return !hidden || (focused == .amount(id) && typed.contains(id)) ? parts[index].amount : ""
                },
                set: { value in
                    guard let index = partIndex(id) else { return }
                    guard !hidden || focused == .amount(id) else { return }
                    typed.insert(id)
                    parts[index].amount = value
                })
        }

        @ViewBuilder private var stackContent: some View {
            LumenForm {
                NativeRecordCommitFailure(commit: commit) { confirm() }
                Section {
                    NativeTransactionRow(event: event)
                } header: {
                    Text.shell("Original")
                }
                ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
                    partSection(part, index: index)
                }
                Section {
                    if parts.count < NativeRecordSplit.maximumParts {
                        Button {
                            parts.append(Part())
                        } label: {
                            Text.shell("Add part")
                        }
                        .buttonStyle(.actionCapsule)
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
            .lumenSheetTitle("Split purchase")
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
                            Text.shell("Fully split").fontWeight(.medium)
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

        private func useRemainder(_ id: UUID) {
            guard let index = partIndex(id) else { return }
            let others = amounts.enumerated().filter { $0.offset != index }.compactMap(\.element)
            guard let left = NativeRecordSplit.remainderIfAvailable(of: event, amounts: others), left.isPositive else {
                parts[index].amount = ""
                return
            }
            parts[index].amount = NativeOverviewInputText.number(left.amount, locale: locale)
        }

        private func fillOtherPart(after id: UUID) {
            guard parts.count == 2, let other = parts.first(where: { $0.id != id }), other.amount.isEmpty,
                partIndex(id).flatMap({ amounts[$0] })?.isPositive == true
            else { return }
            useRemainder(other.id)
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
        private func partSection(_ part: Part, index: Int) -> some View {
            Section {
                TextField(text: amountBinding(part.id)) { Text.shell("Amount").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .focused($focused, equals: .amount(part.id))
                    .monospacedDigit()
                    .accessibilityLabel(Text.shell("Amount, part \(index + 1)"))
                    .accessibilityIdentifier("native.record.split.amount.\(index)")
                Button {
                    useRemainder(part.id)
                } label: {
                    Text.shell("Use remainder")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityLabel(Text.shell("Use remainder, part \(index + 1)"))
                .accessibilityIdentifier("native.record.split.remainder.\(index)")
                categoryRow(part, index: index)
                noteRow(part.id, index: index)
                if parts.count > 2 {
                    Button(role: .destructive) {
                        guard parts.count > 2, let index = partIndex(part.id) else { return }
                        if focused == .amount(part.id) || focused == .note(part.id) { focused = nil }
                        parts.remove(at: index)
                    } label: {
                        Text.shell("Remove part")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityLabel(Text.shell("Remove part \(index + 1)"))
                }
            } header: {
                Text.shell("Part \(index + 1)")
            }
        }

        @ViewBuilder private func categoryRow(_ part: Part, index: Int) -> some View {
            let picker = Picker(selection: use(part.id)) {
                Text.shell("No category").tag(Use.category(nil))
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
                let name = useName(part)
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

        private var destinations: [AccountUnit] {
            guard let movement = event.movements.first, let currency else { return [] }
            return (ledger.book?.units ?? []).filter {
                $0.metadata.state.isActive && $0.currency == currency && $0.id != movement.accountUnit.id
            }
        }

        private func use(_ id: UUID) -> Binding<Use> {
            Binding(
                get: {
                    guard let index = partIndex(id) else { return .category(nil) }
                    return parts[index].transfer.map(Use.transfer) ?? .category(parts[index].category)
                },
                set: { value in
                    guard let index = partIndex(id) else { return }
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
                Text.shell("No category")
            }
        }

        @ViewBuilder private func noteRow(_ id: UUID, index: Int) -> some View {
            if hidden {
                LabeledContent {
                    Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Note")
                }
            } else {
                TextField(
                    text: Binding(
                        get: { partIndex(id).map { parts[$0].note } ?? "" },
                        set: { if let index = partIndex(id) { parts[index].note = $0 } }),
                    axis: .vertical
                ) { Text.shell("Note").foregroundStyle(Lumen.secondaryInk) }
                .focused($focused, equals: .note(id))
                .accessibilityLabel(Text.shell("Note, part \(index + 1)"))
                .accessibilityIdentifier("native.record.split.note.\(index)")
            }
        }
    }
#endif
