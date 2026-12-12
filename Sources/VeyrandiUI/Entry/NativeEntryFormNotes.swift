#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryArchivedAccountBanner: View {
        let entry: NativeEntrySession
        @Environment(\.amountsHidden) private var hidden

        private var archived: Account? {
            guard let book = entry.book, let source = entry.draft?.source,
                let unit = book.units.first(where: { $0.id == source.id }),
                let account = book.accounts.first(where: { $0.id == unit.account.id }),
                account.metadata.state == .archived
            else { return nil }
            return account
        }

        var body: some View {
            if let archived {
                VStack(alignment: .leading, spacing: 8) {
                    Group {
                        if hidden {
                            Text.shell("This account is archived. Choose another account.")
                        } else {
                            Text.shell("\(archived.name) is archived. Choose another account.")
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Button {
                        entry.updateInput { $0.source = nil }
                    } label: {
                        Text.shell("Choose account")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.entry.archivedAccount.choose")
                }
                .accessibilityIdentifier("native.entry.archivedAccount")
            }
        }
    }

    struct NativeEntryDuplicateHint: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale

        var body: some View {
            if let draft = entry.draft, draft.prepared == nil, let book = entry.book,
                let match = NativeEntryDuplicate.match(
                    draft, book: book, arithmetic: entry.defaults?.arithmetic == true)
            {
                Label {
                    Text.shell("Possible duplicate: a record with this amount is saved on this day.")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.entry.duplicate")
                .id(match.id)
            }
        }
    }

    struct NativeEntryCategoryChipRow: View {
        let entry: NativeEntrySession
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            if let book = entry.book, let draft = entry.draft, draft.purpose != .depositExposure,
                let today = NativeFinancialDay.from(entry.instant(referenceDate))
            {
                let chips = NativeEntryCategoryChips.chips(for: draft.kind, in: book, today: today)
                if !chips.isEmpty, textSize < .accessibility3 {
                    ViewThatFits(in: .horizontal) {
                        grid(chips, columns: 3, draft: draft).fixedSize(horizontal: true, vertical: false)
                        grid(chips, columns: 2, draft: draft).fixedSize(horizontal: true, vertical: false)
                        grid(chips, columns: 1, draft: draft)
                    }
                }
            }
        }

        private func grid(_ chips: [VeyrandiCore.Category], columns: Int, draft: NativeEntryDraft) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                row(chips.prefix(columns), draft: draft)
                if chips.count > columns {
                    row(chips.dropFirst(columns).prefix(columns), draft: draft)
                }
            }
        }

        private func row(_ chips: ArraySlice<VeyrandiCore.Category>, draft: NativeEntryDraft) -> some View {
            HStack(spacing: 4) {
                ForEach(chips, id: \.id) { category in
                    let reference = ScopedReference<VeyrandiCore.Category>(spaceID: entry.spaceID, id: category.id)
                    let selected = draft.category == reference
                    Button {
                        entry.updateInput { $0.category = selected ? nil : reference }
                    } label: {
                        Text(verbatim: category.name)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(.quaternary, in: .capsule)
                            .overlay(alignment: .topTrailing) {
                                if selected {
                                    Image(systemName: "checkmark.circle.fill").font(.footnote)
                                        .symbolRenderingMode(.hierarchical).accessibilityHidden(true)
                                }
                            }
                            .frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("native.entry.categoryChip.\(category.name)")
                }
            }
        }
    }

    struct NativeEntrySavedSummary: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var event: LedgerEvent? {
            guard let id = entry.draft?.eventID else { return nil }
            return entry.book?.events.first { $0.id == id }
        }

        var body: some View {
            if let event, let book = entry.book {
                let payee = event.components.compactMap(\.counterparty).first.flatMap { reference in
                    book.catalog.counterparties.first { $0.id == reference.id }?.name
                }
                let movement = event.movements.first
                VStack(spacing: 4) {
                    if let payee, !hidden { Text(verbatim: payee) }
                    if let movement {
                        if !hidden, let unit = book.units.first(where: { $0.id == movement.accountUnit.id }),
                            let account = book.accounts.first(where: { $0.id == unit.account.id })
                        {
                            Text(verbatim: account.name).font(.subheadline)
                        }
                        if !hidden, event.content.classifications.count == 1,
                            let reference = event.content.classifications.first?.category,
                            let category = book.catalog.categories.first(where: { $0.id == reference.id })
                        {
                            Text(verbatim: category.name).font(.subheadline)
                        }
                        Text(verbatim: hidden ? "••••" : Localizer(locale: locale).money(movement.amount, signed: true))
                            .monospacedDigit().fixedSize(horizontal: true, vertical: false)
                            .accessibilityLabel(Text.shell("Amount hidden"), isEnabled: hidden)
                            .accessibilityIdentifier("native.entry.saved.amount")
                    }
                }
            } else {
                Text.shell("Your record is stored in this space.")
            }
        }
    }

    extension NativeEntryForm {
        func keyboard(for keyPath: WritableKeyPath<NativeEntryDraft, String>) -> UIKeyboardType {
            guard keyPath == \.amountText, let defaults = entry.defaults else { return .numbersAndPunctuation }
            return defaults.keypad == .decimal && !defaults.arithmetic ? .decimalPad : .numbersAndPunctuation
        }
    }
#endif
